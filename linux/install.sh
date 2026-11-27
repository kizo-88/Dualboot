#!/usr/bin/env bash
# Arch Linux + Windows dual-boot installer (UEFI, GRUB, shared EFI partition).
# Run from the Arch live USB as root:  bash install.sh [--dry-run] [--config FILE]
#
# Installs Arch into the largest unallocated space on the Windows disk, reuses the
# Windows EFI partition (never formats it) and sets up GRUB with Windows in the menu.
# Nothing is written to disk until you type "yes". --dry-run only shows the plan.
# Optional: export GEMINI_API_KEY=... first to get an AI review of the plan, and
# fix commands if a step fails (each runs only after you press y; AI_RUN=0 = advice only).
set -Eeuo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

usage() { sed -n '2,9p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; }

DRY_RUN=0
CONFIG="$SCRIPT_DIR/config.env"
ALLOW_NON_LIVE=0
while (($#)); do
  case $1 in
    --dry-run) DRY_RUN=1 ;;
    --config) [[ $# -ge 2 ]] || die "--config needs a file"; CONFIG=$2; shift ;;
    --not-live) ALLOW_NON_LIVE=1 ;; # for testing only
    -h | --help) usage; exit 0 ;;
    *) die "Unknown option: $1 (see --help)" ;;
  esac
  shift
done

if [[ -f $CONFIG ]]; then
  # shellcheck source=/dev/null
  source "$CONFIG"
fi
: "${HOSTNAME_NEW:=}" "${USERNAME:=}" "${TIMEZONE:=}"
: "${LOCALE:=en_US.UTF-8}" "${KEYMAP:=us}"
: "${ROOT_SIZE_GB:=}" "${MIN_FREE_GB:=30}"
: "${DESKTOP:=none}" "${GPU_DRIVER:=auto}" "${SWAP:=zram}" "${EXTRA_PACKAGES:=}"
: "${BOOTLOADER_ID:=Arch}" "${GRUB_TIMEOUT_SEC:=10}" "${TARGET_DISK:=}"

LOG=/tmp/dualboot-install.log
: >"$LOG"
exec > >(tee -a "$LOG") 2>&1

AI_SH="$SCRIPT_DIR/ai.sh"
AI_DONE=0       # set when Gemini already looked at the failure
ROOT=""         # the new partition, once created
export AI_CONTEXT="Nothing is installed yet and nothing is mounted at /mnt."

MOUNTED=0
cleanup() {
  if ((MOUNTED)); then
    umount -R /mnt 2>/dev/null || warn "Could not unmount /mnt (run: umount -R /mnt)"
    MOUNTED=0
  fi
}
on_error() {
  local rc=$? cmd=$BASH_COMMAND line=${BASH_LINENO[0]}
  trap - ERR
  warn "Step failed (exit $rc) at line $line: $cmd"
  warn "Full log: $LOG"
  if [[ -n ${GEMINI_API_KEY:-} ]] && ((AI_DONE == 0)); then
    info "Asking Gemini how to fix it (sends the last log lines, no passwords)"
    "$AI_SH" fix "$cmd" "$rc" "$LOG" || warn "Gemini request failed."
  fi
  if [[ -n $ROOT ]]; then
    warn "The new partition $ROOT was already created. Before running the installer again,"
    warn "delete it in 'cfdisk' (select $ROOT -> Delete -> Write) so its space is free again."
  fi
  cleanup
  exit "$rc"
}
trap on_error ERR
trap 'warn "Interrupted."; cleanup; exit 130' INT TERM

valid_hostname() { [[ $1 =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$ ]]; }
valid_user() { [[ $1 =~ ^[a-z_][a-z0-9_-]{0,31}$ && $1 != root ]]; }
valid_tz() { [[ -n $1 && $1 != *..* && -f /usr/share/zoneinfo/$1 ]]; }

# ---------------------------------------------------------------- preflight
info "Checking the system"
require_root
require_uefi
if ! is_live_iso && ((ALLOW_NON_LIVE == 0)); then
  die "Run this from the Arch live USB (it installs a NEW system). To fix GRUB on an existing install use repair.sh."
fi
for c in lsblk sfdisk blkid blockdev partx udevadm mkfs.ext4 pacstrap genfstab arch-chroot efibootmgr curl findmnt numfmt; do
  command -v "$c" >/dev/null || die "Missing command: $c"
done
curl -fsS --max-time 15 -o /dev/null https://archlinux.org ||
  die "No internet. For Wi-Fi run: iwctl  ->  station wlan0 connect \"WIFI_NAME\"  -> exit, then try again."
if mountpoint -q /mnt; then die "/mnt is already in use; run 'umount -R /mnt' and start again."; fi
ok "root, UEFI mode and internet"

# ---------------------------------------------------------------- detect
info "Looking for Windows and free space"
ESP=$(find_windows_esp)
[[ -n $ESP ]] || die "No EFI partition with Windows Boot Manager found. Is Windows installed in UEFI mode?"
ok "Windows EFI partition: $ESP"

DISK=${TARGET_DISK:-$(lsblk -rnpo PKNAME "$ESP")}
[[ -b $DISK && $(lsblk -rnpo TYPE "$DISK" | head -n1) == disk ]] || die "Not a disk: $DISK"

read -r ESP_FREE_KB ESP_HAS_ID < <(esp_info "$ESP" "$BOOTLOADER_ID")
((ESP_FREE_KB >= 10240)) || die "The EFI partition has only $((ESP_FREE_KB / 1024)) MB free; GRUB needs about 10 MB."
if ((ESP_HAS_ID)); then
  warn "\\EFI\\$BOOTLOADER_ID already exists on the EFI partition (another Linux?). It will be overwritten."
  warn "To keep it, set BOOTLOADER_ID=ArchNew in config.env and run again."
fi
if lsblk -rnpo FSTYPE "$DISK" | grep -qx BitLocker; then
  warn "BitLocker is on for a Windows partition. Have your recovery key ready (https://aka.ms/myrecoverykey)."
fi

SECTOR=$(blockdev --getss "$DISK")
if ! read -r FREE_START FREE_END FREE_SECTORS < <(largest_free "$DISK"); then
  die "No unallocated space on $DISK. In Windows: Disk Management -> right-click C: -> Shrink Volume (or run windows/prep.ps1)."
fi
FREE_BYTES=$((FREE_SECTORS * SECTOR))
((FREE_BYTES >= MIN_FREE_GB * 1024 ** 3)) ||
  die "Largest free space on $DISK is only $(human "$FREE_BYTES"); need at least ${MIN_FREE_GB} GiB. Shrink C: more in Windows."
SIZE_SPEC=""
NEW_BYTES=$FREE_BYTES
if [[ -n $ROOT_SIZE_GB ]]; then
  [[ $ROOT_SIZE_GB =~ ^[0-9]+$ ]] || die "ROOT_SIZE_GB must be a whole number"
  ((ROOT_SIZE_GB * 1024 ** 3 + 1024 ** 2 <= FREE_BYTES)) || die "ROOT_SIZE_GB=$ROOT_SIZE_GB is bigger than the free space ($(human "$FREE_BYTES"))"
  SIZE_SPEC="${ROOT_SIZE_GB}GiB"
  NEW_BYTES=$((ROOT_SIZE_GB * 1024 ** 3))
fi
ok "Free space: $(human "$FREE_BYTES") on $DISK (sectors $FREE_START-$FREE_END)"

# ---------------------------------------------------------------- questions
info "A few questions (put the answers in config.env to skip these)"
until valid_hostname "$HOSTNAME_NEW"; do ask HOSTNAME_NEW "Computer name (letters, digits, -)" archpc; done
until valid_user "$USERNAME"; do ask USERNAME "Your username (lowercase, no spaces)"; done
until valid_tz "$TIMEZONE"; do ask TIMEZONE "Time zone, e.g. Asia/Kuala_Lumpur or Europe/London"; done
[[ $LOCALE =~ ^[A-Za-z_]+\.[A-Za-z0-9-]+$ ]] || die "Bad LOCALE: $LOCALE"
[[ $GRUB_TIMEOUT_SEC =~ ^[0-9]+$ ]] || die "GRUB_TIMEOUT_SEC must be a number"

# ---------------------------------------------------------------- packages
PKGS=(base linux linux-firmware base-devel networkmanager sudo nano vim git man-db
  grub efibootmgr os-prober ntfs-3g dosfstools mtools)
if grep -q GenuineIntel /proc/cpuinfo; then PKGS+=(intel-ucode); fi
if grep -q AuthenticAMD /proc/cpuinfo; then PKGS+=(amd-ucode); fi

NVIDIA=0
case $GPU_DRIVER in
  auto) if lspci 2>/dev/null | grep -Eiq '(vga|3d).*nvidia'; then NVIDIA=1; fi ;;
  nvidia-open) NVIDIA=1 ;;
  none) ;;
  *) die "GPU_DRIVER must be auto, nvidia-open or none" ;;
esac
if ((NVIDIA)); then PKGS+=(nvidia-open nvidia-utils); fi

DM=""
case $DESKTOP in
  none) ;;
  kde) PKGS+=(plasma-meta sddm konsole dolphin pipewire pipewire-pulse wireplumber); DM=sddm ;;
  gnome) PKGS+=(gnome gdm pipewire pipewire-pulse wireplumber); DM=gdm ;;
  *) die "DESKTOP must be none, kde or gnome" ;;
esac

case $SWAP in
  zram) PKGS+=(zram-generator) ;;
  none) ;;
  *) die "SWAP must be zram or none" ;;
esac

if [[ -n $EXTRA_PACKAGES ]]; then
  read -ra extra <<<"$EXTRA_PACKAGES"
  PKGS+=("${extra[@]}")
fi

# ---------------------------------------------------------------- plan
GPU_LABEL=none
if ((NVIDIA)); then GPU_LABEL="nvidia-open (RTX 20xx / GTX 16xx and newer)"; fi
MODEL=$(lsblk -dno MODEL "$DISK" | xargs || true)
PLAN=$(cat <<EOF
  Disk ............ $DISK (${MODEL:-unknown model}, $(human "$(blockdev --getsize64 "$DISK")"))
  New partition ... $(human "$NEW_BYTES") ext4 for Arch, in the free space starting at sector $FREE_START
                    -> only this NEW partition gets formatted. Nothing else on the disk changes.
  EFI partition ... $ESP (shared with Windows, mounted at /boot/efi, NOT formatted)
  Bootloader ...... GRUB as \\EFI\\$BOOTLOADER_ID\\grubx64.efi, Windows in the menu, Arch first in boot order
  System .......... host $HOSTNAME_NEW, user $USERNAME, $TIMEZONE, $LOCALE, keymap $KEYMAP
  Desktop ......... $DESKTOP | GPU driver: $GPU_LABEL | swap: $SWAP
  Packages ........ ${PKGS[*]}
EOF
)
info "Current layout of $DISK"
lsblk -o NAME,SIZE,FSTYPE,PARTTYPENAME,LABEL "$DISK"
info "Plan"
printf '%s\n' "$PLAN"

if [[ -n ${GEMINI_API_KEY:-} ]]; then
  info "Asking Gemini to double-check the plan (sends the disk layout, no passwords)"
  {
    echo "Disk layout:"; lsblk -o NAME,SIZE,FSTYPE,PARTTYPENAME,LABEL,MOUNTPOINTS
    echo; echo "Partition table of $DISK:"; sfdisk --dump "$DISK"
    echo; echo "UEFI boot entries:"; efibootmgr
    echo; echo "Plan:"; printf '%s\n' "$PLAN"
  } | "$SCRIPT_DIR/ai.sh" review || warn "Gemini review failed; continuing without it."
else
  echo
  echo "  Tip: export GEMINI_API_KEY=... before running to get an AI second opinion on this plan."
fi

if ((DRY_RUN)); then
  ok "Dry run: nothing was changed."
  exit 0
fi

# ---------------------------------------------------------------- passwords + go
info "Passwords"
read_password "Password for $USERNAME" USER_PW
if confirm "Use the same password for root?"; then ROOT_PW=$USER_PW; else read_password "Password for root" ROOT_PW; fi

echo
read -r -p "Create and FORMAT the new Arch partition on $DISK as shown above? Type 'yes' to start: " answer </dev/tty
[[ $answer == yes ]] || die "Cancelled. Nothing was changed."

# ---------------------------------------------------------------- partition
info "Creating the Arch partition"
BACKUP=/tmp/ptable-$(basename "$DISK")-$(date +%Y%m%d-%H%M%S).sfdisk
sfdisk --dump "$DISK" >"$BACKUP"
ok "Partition table backed up to $BACKUP"
mapfile -t BEFORE < <(list_parts "$DISK")

spec="start=$FREE_START, type=$LINUX_GUID, name=\"Arch Linux\""
if [[ -n $SIZE_SPEC ]]; then spec="start=$FREE_START, size=$SIZE_SPEC, type=$LINUX_GUID, name=\"Arch Linux\""; fi
echo "$spec" | sfdisk --append --wipe-partitions always "$DISK"
udevadm settle
partx -u "$DISK" 2>/dev/null || true
udevadm settle

mapfile -t AFTER < <(list_parts "$DISK")
ROOT=$(comm -13 <(printf '%s\n' "${BEFORE[@]}" | sort) <(printf '%s\n' "${AFTER[@]}" | sort))
[[ -n $ROOT && $ROOT != *$'\n'* ]] || die "Could not identify the new partition (got: '$ROOT'). Check lsblk and the log."
NEW_TYPE=$(lsblk -rnpo PARTTYPE "$ROOT")
[[ ${NEW_TYPE,,} == "$LINUX_GUID" ]] || die "New partition $ROOT has an unexpected type; stopping."
ok "New partition: $ROOT"

info "Formatting $ROOT as ext4 and mounting"
mkfs.ext4 -F -L ArchLinux "$ROOT"
mount "$ROOT" /mnt
MOUNTED=1
mount --mkdir "$ESP" /mnt/boot/efi
export AI_CONTEXT="The new Arch system is on $ROOT, mounted at /mnt, with the EFI partition at /mnt/boot/efi. Run commands for it as: arch-chroot /mnt <command>."
ok "Mounted $ROOT on /mnt and $ESP on /mnt/boot/efi"

# ---------------------------------------------------------------- install
info "Installing packages (this takes a while)"
timedatectl set-ntp true || true
run_step "Updating the package keyring" pacman -Sy --noconfirm --needed archlinux-keyring
run_step "Installing packages" pacstrap -K /mnt "${PKGS[@]}"
genfstab -U /mnt >>/mnt/etc/fstab
ok "Base system installed, fstab written"

info "Configuring the new system"
cat >/mnt/root/dualboot-setup.sh <<'CHROOT'
set -euo pipefail
say() { printf '  -> %s\n' "$*"; }

say "Time zone and clock"
ln -sf "/usr/share/zoneinfo/$TIMEZONE" /etc/localtime
hwclock --systohc

say "Locale $LOCALE, keymap $KEYMAP"
loc_re=${LOCALE//./\\.}
sed -i -E "s/^#[[:space:]]*(${loc_re}[[:space:]])/\1/" /etc/locale.gen
grep -qE "^${loc_re}[[:space:]]" /etc/locale.gen || { echo "Locale $LOCALE not found in /etc/locale.gen" >&2; exit 1; }
locale-gen
echo "LANG=$LOCALE" >/etc/locale.conf
echo "KEYMAP=$KEYMAP" >/etc/vconsole.conf

say "Hostname $HOSTNAME_NEW"
echo "$HOSTNAME_NEW" >/etc/hostname
cat >/etc/hosts <<EOF
127.0.0.1   localhost
::1         localhost
127.0.1.1   $HOSTNAME_NEW.localdomain $HOSTNAME_NEW
EOF

say "User $USERNAME (sudo via wheel group)"
id "$USERNAME" &>/dev/null || useradd -m -G wheel -s /bin/bash "$USERNAME"
echo '%wheel ALL=(ALL:ALL) ALL' >/etc/sudoers.d/10-wheel
chmod 440 /etc/sudoers.d/10-wheel
visudo -cf /etc/sudoers.d/10-wheel >/dev/null

say "Services"
systemctl enable NetworkManager
if [[ -n $DM ]]; then systemctl enable "$DM"; fi

if [[ $SWAP == zram ]]; then
  say "zram swap"
  printf '[zram0]\nzram-size = min(ram / 2, 8192)\ncompression-algorithm = zstd\n' >/etc/systemd/zram-generator.conf
fi

say "GRUB settings"
set_grub() {
  local key=$1 val=$2 f=/etc/default/grub
  if grep -qE "^#?[[:space:]]*${key}=" "$f"; then
    sed -i -E "s|^#?[[:space:]]*${key}=.*|${key}=${val}|" "$f"
  else
    printf '%s=%s\n' "$key" "$val" >>"$f"
  fi
}
cmdline="loglevel=3 quiet"
if [[ $NVIDIA == 1 ]]; then cmdline+=" nvidia_drm.modeset=1"; fi
set_grub GRUB_TIMEOUT "$GRUB_TIMEOUT_SEC"
set_grub GRUB_TIMEOUT_STYLE menu
set_grub GRUB_DISABLE_OS_PROBER false
set_grub GRUB_CMDLINE_LINUX_DEFAULT "\"$cmdline\""

say "Rebuilding initramfs"
mkinitcpio -P

say "Installing GRUB to the EFI partition"
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id="$BOOTLOADER_ID"
grub-mkconfig -o /boot/grub/grub.cfg

if grep -q "Windows Boot Manager" /boot/grub/grub.cfg; then
  say "Windows found and added to the GRUB menu"
else
  say "Windows not detected inside chroot; it will be added automatically on first boot"
  mkdir -p /var/lib/dualboot
  touch /var/lib/dualboot/regen-grub
  cat >/etc/systemd/system/dualboot-grub-windows.service <<'EOF'
[Unit]
Description=Re-run grub-mkconfig once so Windows shows up in the GRUB menu
ConditionPathExists=/var/lib/dualboot/regen-grub
After=local-fs.target

[Service]
Type=oneshot
ExecStart=/usr/bin/grub-mkconfig -o /boot/grub/grub.cfg
ExecStartPost=/usr/bin/rm -f /var/lib/dualboot/regen-grub

[Install]
WantedBy=multi-user.target
EOF
  systemctl enable dualboot-grub-windows.service
fi
CHROOT

run_step "Configuring the new system" arch-chroot /mnt env \
  TIMEZONE="$TIMEZONE" LOCALE="$LOCALE" KEYMAP="$KEYMAP" HOSTNAME_NEW="$HOSTNAME_NEW" \
  USERNAME="$USERNAME" DM="$DM" SWAP="$SWAP" NVIDIA="$NVIDIA" \
  BOOTLOADER_ID="$BOOTLOADER_ID" GRUB_TIMEOUT_SEC="$GRUB_TIMEOUT_SEC" \
  bash /root/dualboot-setup.sh
rm -f /mnt/root/dualboot-setup.sh

printf '%s:%s\n' "$USERNAME" "$USER_PW" "root" "$ROOT_PW" | arch-chroot /mnt chpasswd
unset USER_PW ROOT_PW
ok "Passwords set"

set_boot_first "$BOOTLOADER_ID" || warn "Set '$BOOTLOADER_ID' first in the BIOS boot order yourself."

# ---------------------------------------------------------------- finish
cp "$BACKUP" /mnt/root/
cp "$LOG" /mnt/root/dualboot-install.log
sync
cleanup

info "Done!"
cat <<EOF
  Arch is installed on $ROOT next to Windows.
  Remove the USB and reboot: GRUB shows "Arch Linux" and "Windows Boot Manager".
  If the PC goes straight to Windows: put '$BOOTLOADER_ID' first in the BIOS boot order,
  or boot the USB again and run repair.sh.
  Log and partition-table backup are saved in /root on the new system.
EOF
if confirm "Reboot now?"; then reboot; fi
