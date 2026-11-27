#!/usr/bin/env bash
# Downloads the dual-boot scripts to /root/dualboot and starts the installer.
# On the Arch live USB (connect Wi-Fi first with iwctl if needed):
#
#   curl -fsSLO https://raw.githubusercontent.com/kizo-88/Dualboot/main/linux/bootstrap.sh
#   bash bootstrap.sh              # or: bash bootstrap.sh --dry-run
#   bash bootstrap.sh repair       # fix GRUB / boot order of an existing install instead
#
# Optional, before running:  export GEMINI_API_KEY=...
set -euo pipefail

RAW=${DUALBOOT_RAW:-https://raw.githubusercontent.com/kizo-88/Dualboot/main/linux}
DEST=${DUALBOOT_DIR:-/root/dualboot}

mkdir -p "$DEST"
for f in lib.sh install.sh repair.sh ai.sh config.env.example; do
  curl -fsSL --retry 3 -o "$DEST/$f" "$RAW/$f"
done
chmod +x "$DEST"/*.sh
echo "Scripts saved in $DEST (edit $DEST/config.env.example and save it as config.env to skip the questions)"
if [[ ${1:-} == repair ]]; then
  shift
  exec bash "$DEST/repair.sh" "$@"
fi
exec bash "$DEST/install.sh" "$@"
