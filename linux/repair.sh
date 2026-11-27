#!/usr/bin/env bash
# Fix the dual-boot menu: reinstall GRUB, re-detect Windows, put Arch first in the UEFI boot order.
# Works from the Arch live USB (finds and mounts your Arch install) or from inside Arch itself.
#
#   bash repair.sh                  live USB, auto-detect the Arch partition
#   bash repair.sh /dev/nvme0n1p6   live USB, use this Arch root partition
#   sudo bash repair.sh             inside the installed Arch
set -Eeuo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"
: "${BOOTLOADER_ID:=Arch}"
AI_SH="$SCRIPT_DIR/ai.sh"   # used by run_step: Gemini suggests fixes if a step fails
LOG=/tmp/dualboot-repair.log
: >"$LOG"
exec > >(tee -a "$LOG") 2>&1

require_root
require_uefi

R=""                                   # root of the Arch system ("" = we are inside it)
in_root() { if [[ -n $R ]]; then arch-chroot "$R" "$@"; else "$@"; fi; }

if is_live_iso; then
  ROOT=${1:-}
  if [[ -z $ROOT ]]; then
    info "Looking for your Arch install"
    mapfile -t roots < <(find_arch_roots)
    ((${#roots[@]})) || die "No Arch Linux install found. Pass the partition: bash repair.sh /dev/XXX (see lsblk -f)"
    ((${#roots[@]} == 1)) || die "Several Arch installs found: ${roots[*]}. Pass one: bash repair.sh /dev/XXX"
    ROOT=${roots[0]}
  fi
  mountpoint -q /mnt && die "/mnt is already in use; run 'umount -R /mnt' first."
  trap 'umount -R /mnt 2>/dev/null || true' EXIT
  mount_arch_root "$ROOT" /mnt
  R=/mnt
  ok "Arch root $ROOT mounted on /mnt"

  # Mount /boot (if separate) and the EFI partition the way the installed fstab says.
  while read -r spec target fstype; do
    case $target in /boot | /boot/efi | /efi) ;; *) continue ;; esac
    dev=$(findfs "$spec" 2>/dev/null || true)
    [[ -n $dev ]] || die "Can't find $spec from /etc/fstab (mount point $target)."
    mount --mkdir "$dev" "/mnt$target"
    ok "Mounted $dev ($fstype) on /mnt$target"
  done < <(awk '$1 !~ /^#/ && NF >= 3 { print $1, $2, $3 }' /mnt/etc/fstab | sort -k2)

  ESP_DIR=$(awk '$1 !~ /^#/ && $3 == "vfat" { print $2; exit }' /mnt/etc/fstab)
  if [[ -z $ESP_DIR ]]; then
    ESP=$(find_windows_esp)
    [[ -n $ESP ]] || die "No EFI partition found in fstab or on any disk."
    ESP_DIR=/boot/efi
    mount --mkdir "$ESP" "/mnt$ESP_DIR"
    warn "EFI partition was not in fstab; mounted $ESP on /mnt$ESP_DIR"
  fi
else
  ESP_DIR=$(findmnt -rno TARGET -t vfat | grep -xE '/(boot/efi|efi|boot)' | head -n1 || true)
  [[ -n $ESP_DIR ]] || die "The EFI partition is not mounted (expected at /boot/efi, /efi or /boot)."
fi
ok "EFI partition is at $ESP_DIR (inside Arch)"

info "Making sure os-prober is installed and enabled"
in_root pacman -Q os-prober ntfs-3g >/dev/null 2>&1 ||
  in_root pacman -S --noconfirm --needed os-prober ntfs-3g
GRUB_DEFAULTS="$R/etc/default/grub"
if ! grep -qx 'GRUB_DISABLE_OS_PROBER=false' "$GRUB_DEFAULTS"; then
  sed -i -E '/^#?[[:space:]]*GRUB_DISABLE_OS_PROBER=/d' "$GRUB_DEFAULTS"
  echo 'GRUB_DISABLE_OS_PROBER=false' >>"$GRUB_DEFAULTS"
  ok "Enabled GRUB_DISABLE_OS_PROBER=false"
fi

info "Reinstalling GRUB and rebuilding the menu"
if [[ -n $R ]]; then
  export AI_CONTEXT="Running from the live USB. The Arch install is mounted at /mnt (EFI at /mnt$ESP_DIR). Run commands for it as: arch-chroot /mnt <command>."
else
  export AI_CONTEXT="Running inside the installed Arch system (EFI at $ESP_DIR). Nothing is mounted at /mnt."
fi
run_step "Installing GRUB" in_root grub-install --target=x86_64-efi --efi-directory="$ESP_DIR" --bootloader-id="$BOOTLOADER_ID"
run_step "Building the GRUB menu" in_root grub-mkconfig -o /boot/grub/grub.cfg
if grep -q "Windows Boot Manager" "$R/boot/grub/grub.cfg"; then
  ok "Windows is in the GRUB menu"
else
  warn "Windows was not detected. If running from the live USB, boot into Arch and run: sudo grub-mkconfig -o /boot/grub/grub.cfg"
fi

info "UEFI boot order"
set_boot_first "$BOOTLOADER_ID" || true
efibootmgr
ok "Done. Reboot to check the menu."
