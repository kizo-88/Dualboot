#!/usr/bin/env bash
# Shared helpers for install.sh and repair.sh. Source this file, don't run it.

ESP_GUID="c12a7328-f81f-11d2-ba4b-00a0c93ec93b"   # EFI System Partition
LINUX_GUID="0fc63daf-8483-4772-8e79-3d69d8477de4" # Linux filesystem

if [[ -t 1 ]]; then
  C_R=$'\e[31m' C_G=$'\e[32m' C_Y=$'\e[33m' C_B=$'\e[1;34m' C_0=$'\e[0m'
else
  C_R='' C_G='' C_Y='' C_B='' C_0=''
fi

info() { printf '\n%s==>%s %s\n' "$C_B" "$C_0" "$*"; }
ok()   { printf '%s  ok%s  %s\n' "$C_G" "$C_0" "$*"; }
warn() { printf '%s  !!%s  %s\n' "$C_Y" "$C_0" "$*" >&2; }
die()  { printf '%sERROR:%s %s\n' "$C_R" "$C_0" "$*" >&2; exit 1; }

# ask VAR "Prompt" [default]  -> reads an answer from the keyboard into VAR
ask() {
  local _answer
  read -r -p "$2${3:+ [$3]}: " _answer </dev/tty
  printf -v "$1" '%s' "${_answer:-${3:-}}"
}

# confirm "Question"  -> success only if the user answers y
confirm() {
  local _a
  read -r -p "$1 [y/N] " _a </dev/tty
  [[ $_a =~ ^[Yy]$ ]]
}

# read_password "Prompt" VAR  -> asks twice, hidden, must match and not be empty
read_password() {
  local p1 p2
  while :; do
    read -rs -p "$1: " p1 </dev/tty; echo
    read -rs -p "Type it again: " p2 </dev/tty; echo
    if [[ -n $p1 && $p1 == "$p2" ]]; then break; fi
    warn "Empty or didn't match, try again."
  done
  printf -v "$2" '%s' "$p1"
}

# run_step "Description" CMD ARGS...
# Runs one command. If it fails and GEMINI_API_KEY is set, Gemini suggests fix commands
# (each runs only after you press y), then you can retry the step. Needs $AI_SH and $LOG.
run_step() {
  local desc=$1 rc
  shift
  while :; do
    if "$@"; then return 0; else rc=$?; fi
    warn "$desc failed (exit $rc)"
    if [[ -n ${GEMINI_API_KEY:-} && -n ${AI_SH:-} ]]; then
      info "Asking Gemini how to fix it (sends the last log lines, no passwords)"
      "$AI_SH" fix "$*" "$rc" "${LOG:-/dev/null}" || warn "Gemini request failed."
    fi
    if ! confirm "Retry: $desc?"; then
      AI_DONE=1
      return "$rc"
    fi
  done
}

human() { numfmt --to=iec --suffix=iB --round=nearest --format='%.1f' "$1"; }

is_live_iso() { [[ -d /run/archiso ]]; }

require_root() {
  [[ $EUID -eq 0 ]] || die "Run as root (on the live USB you already are; on an installed system use sudo)."
}

require_uefi() {
  [[ -d /sys/firmware/efi ]] ||
    die "Not booted in UEFI mode. In the BIOS turn CSM/Legacy OFF and boot the USB's 'UEFI' entry."
}

# Prints the ESP that contains Windows Boot Manager (e.g. /dev/nvme0n1p2), or nothing.
find_windows_esp() {
  local part cur mp found=""
  while read -r part; do
    cur=$(findmnt -rno TARGET -S "$part" | head -n1 || true)
    if [[ -n $cur ]]; then
      [[ -f $cur/EFI/Microsoft/Boot/bootmgfw.efi ]] && found=$part
    else
      mp=$(mktemp -d)
      if mount -o ro "$part" "$mp" 2>/dev/null; then
        [[ -f $mp/EFI/Microsoft/Boot/bootmgfw.efi ]] && found=$part
        umount "$mp"
      fi
      rmdir "$mp"
    fi
    if [[ -n $found ]]; then break; fi
  done < <(lsblk -rnpo PATH,PARTTYPE | awk -v g="$ESP_GUID" 'tolower($2) == g { print $1 }')
  if [[ -n $found ]]; then printf '%s\n' "$found"; fi
}

# esp_info ESP BOOTLOADER_ID -> prints "<free KiB> <1 if \EFI\<id> already exists else 0>"
esp_info() {
  local esp=$1 id=$2 cur mp free has=0
  cur=$(findmnt -rno TARGET -S "$esp" | head -n1 || true)
  if [[ -n $cur ]]; then mp=$cur; else mp=$(mktemp -d); mount -o ro "$esp" "$mp"; fi
  free=$(df --output=avail -k "$mp" | tail -n1 | tr -d ' ')
  [[ -d $mp/EFI/$id ]] && has=1
  if [[ -z $cur ]]; then umount "$mp"; rmdir "$mp"; fi
  echo "$free $has"
}

# Prints "start end sectors" of the largest unallocated region on a disk (or image file).
largest_free() {
  sfdisk --list-free "$1" | awk '
    $1 ~ /^[0-9]+$/ && $2 ~ /^[0-9]+$/ && $3 ~ /^[0-9]+$/ {
      if ($3 + 0 > best) { best = $3 + 0; s = $1; e = $2 }
    }
    END { if (best) print s, e, best }'
}

list_parts() { lsblk -rnpo PATH,TYPE "$1" | awk '$2 == "part" { print $1 }'; }

# Prints every partition that holds an Arch Linux root (ext4 / xfs / btrfs, incl. btrfs @ subvolume).
find_arch_roots() {
  local dev fstype mp
  mp=$(mktemp -d)
  while read -r dev fstype; do
    case $fstype in ext4 | xfs | btrfs) ;; *) continue ;; esac
    if mount -o ro "$dev" "$mp" 2>/dev/null; then
      if [[ -f $mp/etc/arch-release || -f $mp/@/etc/arch-release ]]; then echo "$dev"; fi
      umount "$mp"
    fi
  done < <(lsblk -rnpo PATH,FSTYPE)
  rmdir "$mp"
}

# mount_arch_root DEV TARGET  (handles btrfs with an @ subvolume)
mount_arch_root() {
  mount "$1" "$2"
  if [[ ! -f $2/etc/arch-release && -d $2/@ ]]; then
    umount "$2"
    mount -o subvol=@ "$1" "$2"
  fi
  [[ -f $2/etc/arch-release ]] || { umount "$2"; die "$1 does not look like an Arch Linux root."; }
}

# set_boot_first LABEL -> moves the UEFI boot entry called LABEL to the front of BootOrder
set_boot_first() {
  local label=$1 num order rest
  num=$(efibootmgr | awk -v l="$label" '
    /^Boot[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]/ {
      line = $0; id = substr(line, 5, 4)
      sub(/^Boot[0-9A-Fa-f]+\*? +/, "", line); sub(/\t.*/, "", line)
      if (line == l) { print id; exit }
    }')
  if [[ -z $num ]]; then
    warn "No UEFI boot entry named '$label' found."
    return 1
  fi
  order=$(efibootmgr | sed -n 's/^BootOrder: //p')
  rest=$(tr ',' '\n' <<<"$order" | grep -vix "$num" | paste -sd, || true)
  efibootmgr -o "${num}${rest:+,$rest}" >/dev/null
  ok "UEFI boot order: '$label' (Boot$num) is first"
}
