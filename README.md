<!-- dotart-readme -->
<div align="center">

```
⣿⣿⣿⣿⣷⣶⣄⠀⠀⢸⣿⡇⠀⠀⠀⣿⣿⠀⠀⠀⠀⣼⣿⣿⡆⠀⠀⠀⠀⢸⣿⡇⠀⠀⠀⠀⠀⠀⢸⣿⣿⣿⣿⣷⣦⡀⠀⠀⢠⣶⣿⣿⣿⣷⣄⠀⠀⠀⣠⣾⣿⣿⣿⣦⡀⠀⠀⣿⣿⣿⣿⣿⣿⣿⣿
⣿⣿⠀⠀⠈⢻⣿⡆⠀⢸⣿⡇⠀⠀⠀⣿⣿⠀⠀⠀⢠⣿⡏⣿⣷⠀⠀⠀⠀⢸⣿⡇⠀⠀⠀⠀⠀⠀⢸⣿⡇⠀⠀⢸⣿⡷⠀⠀⣿⣿⠁⠀⠀⢻⣿⡆⠀⢰⣿⡟⠀⠀⠈⣿⣿⠀⠀⠀⠀⠀⣿⣿⠀⠀⠀
⣿⣿⠀⠀⠀⢸⣿⡇⠀⢸⣿⡇⠀⠀⠀⣿⣿⠀⠀⠀⣼⣿⠃⢸⣿⡆⠀⠀⠀⢸⣿⡇⠀⠀⠀⠀⠀⠀⢸⣿⣧⣤⣤⣾⡟⠃⠀⠀⣿⣿⠀⠀⠀⢸⣿⡇⠀⢸⣿⡇⠀⠀⠀⣿⣿⠀⠀⠀⠀⠀⣿⣿⠀⠀⠀
⣿⣿⠀⠀⠀⢸⣿⡇⠀⢸⣿⡇⠀⠀⠀⣿⣿⠀⠀⢠⣿⣿⣀⣈⣿⣷⠀⠀⠀⢸⣿⡇⠀⠀⠀⠀⠀⠀⢸⣿⡏⠉⠉⠻⣿⣦⠀⠀⣿⣿⠀⠀⠀⢸⣿⡇⠀⢸⣿⡇⠀⠀⠀⣿⣿⠀⠀⠀⠀⠀⣿⣿⠀⠀⠀
⣿⣿⠀⠀⢀⣼⣿⠇⠀⢸⣿⣇⠀⠀⢠⣿⡿⠀⠀⣼⣿⠟⠛⠛⢻⣿⡆⠀⠀⢸⣿⡇⠀⠀⠀⠀⠀⠀⢸⣿⡇⠀⠀⢀⣿⣿⠀⠀⣿⣿⡀⠀⠀⣼⣿⠇⠀⠸⣿⣧⠀⠀⢀⣿⣿⠀⠀⠀⠀⠀⣿⣿⠀⠀⠀
⣿⣿⣿⣿⡿⠿⠋⠀⠀⠀⠻⢿⣿⣿⣿⠟⠁⠀⢠⣿⡿⠀⠀⠀⠈⣿⣷⠀⠀⢸⣿⣿⣿⣿⣿⣿⡇⠀⢸⣿⣿⣿⣿⡿⠟⠁⠀⠀⠘⠿⣿⣿⣿⡿⠋⠀⠀⠀⠙⢿⣿⣿⣿⠟⠁⠀⠀⠀⠀⠀⣿⣿⠀⠀⠀
```

**Scripts that set up an Arch Linux + Windows dual boot almost by themselves, with an optional Gemini AI helper, plus the full manual guide below.**

```
● ○ ○ ● ○ ○ ● ○ ○ ● ○ ○ ● ○ ○ ● ○ ○ ● ○ ○ ● ○ ○ ● ○ ○ ● ○ ○ ●
```

</div>

## ● At a glance

| | |
|---|---|
| **Repo** | [kizo-88/Dualboot](https://github.com/kizo-88/Dualboot) |

---

## ○ Full documentation

Scripts that set up an Arch Linux + Windows dual boot almost by themselves, with an optional Gemini AI helper, plus the full manual guide below.

New here? Start with one of these:

| Format | What it is |
|---|---|
| [**A–Z tutorial**](TUTORIAL.md) | Every step from downloads to first boot, the problems we found while building this and how we fixed them, and the errors you may hit with their solutions |
| [**Word document**](tutorial/Dualboot-AZ-Tutorial.docx) | The same A–Z tutorial as a .docx, with the slide images, for printing or offline reading |
| [**Screen video**](tutorial/dualboot-tutorial.mp4) | About 2½ minutes: every screen you will see (Windows, BIOS, boot menu, Arch terminal, GRUB), with captions and key presses |
| [Slide video](tutorial/dualboot-slides.mp4) | The older 4-minute version made from the slides |
| [**Slides**](#slides) | 21 slides, shown below as images |

## Slides

<a href="tutorial/slides/01-cover.png"><img src="tutorial/slides/01-cover.png" alt="Arch Linux + Windows dual boot: tutorial slides"></a>

<details open>
<summary><b>All 21 slides</b> (click a slide to open it full size)</summary>

<table>
<tr><td align="center" width="50%"><a href="tutorial/slides/02-flow.png"><img src="tutorial/slides/02-flow.png" alt="The whole flow"></a><br><sub>The whole flow</sub></td><td align="center" width="50%"><a href="tutorial/slides/03-roles.png"><img src="tutorial/slides/03-roles.png" alt="Who does what"></a><br><sub>Who does what</sub></td></tr>
<tr><td align="center" width="50%"><a href="tutorial/slides/04-atoz.png"><img src="tutorial/slides/04-atoz.png" alt="The A–Z roadmap"></a><br><sub>The A–Z roadmap</sub></td><td align="center" width="50%"><a href="tutorial/slides/05-downloads.png"><img src="tutorial/slides/05-downloads.png" alt="What you need"></a><br><sub>What you need</sub></td></tr>
<tr><td align="center" width="50%"><a href="tutorial/slides/06-prep.png"><img src="tutorial/slides/06-prep.png" alt="Step 1 · Prepare Windows"></a><br><sub>Step 1 · Prepare Windows</sub></td><td align="center" width="50%"><a href="tutorial/slides/07-bios.png"><img src="tutorial/slides/07-bios.png" alt="Step 2 · BIOS settings"></a><br><sub>Step 2 · BIOS settings</sub></td></tr>
<tr><td align="center" width="50%"><a href="tutorial/slides/08-usb.png"><img src="tutorial/slides/08-usb.png" alt="Step 3 · Start the live USB"></a><br><sub>Step 3 · Start the live USB</sub></td><td align="center" width="50%"><a href="tutorial/slides/09-live.png"><img src="tutorial/slides/09-live.png" alt="Step 4 · Start the installer"></a><br><sub>Step 4 · Start the installer</sub></td></tr>
<tr><td align="center" width="50%"><a href="tutorial/slides/10-dryrun.png"><img src="tutorial/slides/10-dryrun.png" alt="Step 5 · Read the plan"></a><br><sub>Step 5 · Read the plan</sub></td><td align="center" width="50%"><a href="tutorial/slides/11-install.png"><img src="tutorial/slides/11-install.png" alt="Step 6 · Run it for real"></a><br><sub>Step 6 · Run it for real</sub></td></tr>
<tr><td align="center" width="50%"><a href="tutorial/slides/12-safety.png"><img src="tutorial/slides/12-safety.png" alt="Safety built in"></a><br><sub>Safety built in</sub></td><td align="center" width="50%"><a href="tutorial/slides/13-gemini.png"><img src="tutorial/slides/13-gemini.png" alt="The Gemini helper"></a><br><sub>The Gemini helper</sub></td></tr>
<tr><td align="center" width="50%"><a href="tutorial/slides/14-fixmode.png"><img src="tutorial/slides/14-fixmode.png" alt="Fix mode"></a><br><sub>Fix mode</sub></td><td align="center" width="50%"><a href="tutorial/slides/15-firstboot.png"><img src="tutorial/slides/15-firstboot.png" alt="First boot"></a><br><sub>First boot</sub></td></tr>
<tr><td align="center" width="50%"><a href="tutorial/slides/16-repair.png"><img src="tutorial/slides/16-repair.png" alt="Fixing the boot menu"></a><br><sub>Fixing the boot menu</sub></td><td align="center" width="50%"><a href="tutorial/slides/17-trouble.png"><img src="tutorial/slides/17-trouble.png" alt="Troubleshooting"></a><br><sub>Troubleshooting</sub></td></tr>
<tr><td align="center" width="50%"><a href="tutorial/slides/18-problems.png"><img src="tutorial/slides/18-problems.png" alt="Problems we found, and the fixes"></a><br><sub>Problems we found, and the fixes</sub></td><td align="center" width="50%"><a href="tutorial/slides/19-errors1.png"><img src="tutorial/slides/19-errors1.png" alt="Errors: Windows, BIOS, live USB"></a><br><sub>Errors: Windows, BIOS, live USB</sub></td></tr>
<tr><td align="center" width="50%"><a href="tutorial/slides/20-errors2.png"><img src="tutorial/slides/20-errors2.png" alt="Errors: installer, GRUB, Arch"></a><br><sub>Errors: installer, GRUB, Arch</sub></td><td align="center" width="50%"><a href="tutorial/slides/21-end.png"><img src="tutorial/slides/21-end.png" alt="Quick reference"></a><br><sub>Quick reference</sub></td></tr>
</table>

</details>

Slide sources are in [`tutorial/deck/`](tutorial/deck/project/). Rebuild the images with `python3 -I tutorial/build.py tutorial/deck --stills tutorial/slides`.

## Automated setup

```
Windows: prep.ps1  ──►  you: BIOS + boot menu  ──►  live USB: bootstrap.sh / install.sh  ──►  GRUB menu
                                                            │
                                                  Gemini (optional)
                                                  • reviews the plan before anything is written
                                                  • if a step fails: suggests fix commands,
                                                    each runs only after you press y, then retry
```

| File | Runs on | What it does |
|---|---|---|
| [`windows/prep.ps1`](windows/prep.ps1) | Windows (admin) | Checks UEFI / Secure Boot / BitLocker / RAID, turns off Fast Startup, sets UTC clock, shrinks C:, downloads + verifies the Arch ISO, makes a Ventoy USB, reboots to BIOS |
| [`linux/bootstrap.sh`](linux/bootstrap.sh) | Arch live USB | Downloads the scripts below and starts `install.sh` |
| [`linux/install.sh`](linux/install.sh) | Arch live USB | Finds the Windows EFI partition and the free space, shows the plan, then partitions, installs Arch, GRUB + os-prober, NVIDIA (auto), zram, puts Arch first in boot order |
| [`linux/repair.sh`](linux/repair.sh) | Live USB or installed Arch | Reinstalls GRUB, re-detects Windows, fixes the boot order (e.g. after a Windows update) |
| [`linux/ai.sh`](linux/ai.sh) | Anywhere with `curl` + `python3` | Gemini helper: `review`, `fix`, `solve`, `ask`, `explain`, `check` (see [The Gemini helper](#the-gemini-helper)) |
| [`linux/config.env.example`](linux/config.env.example) | — | Optional answers (hostname, user, timezone, desktop…) so the installer doesn't ask |

### Step 1: Windows

Open **PowerShell as Administrator** in this folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\windows\prep.ps1 -DryRun        # shows what it would do
powershell -ExecutionPolicy Bypass -File .\windows\prep.ps1 -ShrinkGB 120  # does it, asking at each step
```

Options: `-ShrinkGB N`, `-UsbDiskNumber N`, `-SkipShrink`, `-SkipDownload`, `-SkipUsb`, `-DownloadDir PATH`.
It asks before every change, and you must type `ERASE` before it wipes the USB.

### Step 2: BIOS (by hand; no script can do this part)

UEFI only (CSM off) · Secure Boot **off** · storage **AHCI** · Fast Boot off · then pick the USB in the boot menu (F8 / F11 / F12 / Esc). Details in [§3](#3-bios--uefi-firmware-settings).

### Step 3: Arch live USB

```bash
iwctl                       # Wi-Fi only:  station wlan0 connect "WIFI_NAME"  then  exit
export GEMINI_API_KEY=...   # optional, free key: https://aistudio.google.com/apikey
curl -fsSLO https://raw.githubusercontent.com/kizo-88/Dualboot/main/linux/bootstrap.sh
bash bootstrap.sh --dry-run # shows the plan, changes nothing
bash bootstrap.sh           # installs; you must type "yes" first
```

Fully hands-off start (Ethernet only): at the live USB's boot menu press `e` / `Tab` and add
`script=https://raw.githubusercontent.com/kizo-88/Dualboot/main/linux/bootstrap.sh` to the kernel line.

### Safety rules built into the installer

- It only creates a **new** partition inside unallocated space. It never deletes, resizes or formats any existing partition.
- It reuses the Windows EFI partition (mounted, **never formatted**) and checks that it has ≥ 10 MB free.
- It backs up the partition table first (`/tmp/ptable-*.sfdisk`, also copied to `/root` on the new system).
- Nothing is written until you type `yes`. `--dry-run` only prints the plan.
- Partitioning and formatting are done by the script's fixed rules, never by the AI.

### Who does what

| Step | You (by hand) | Script (runs commands) | Gemini (optional) |
|---|---|---|---|
| Windows prep | Run `prep.ps1`, answer y/N, type `ERASE` | Checks, Fast Startup off, shrink C:, ISO, USB | — |
| BIOS | Secure Boot off, CSM off, AHCI | — | — |
| Boot USB | F12, pick USB, pick ISO in Ventoy | — | — |
| Live USB | Wi-Fi, `export GEMINI_API_KEY`, run `bootstrap.sh` | Downloads the scripts | — |
| Plan | Answer name / user / time zone, read the plan | Finds EFI + free space, builds the plan | Reviews it: OK or STOP |
| Install | Type passwords, type `yes` | Partition, format, pacstrap, GRUB, boot order | — |
| A step fails | Press **y** for each fix you want, then retry | Stops safely, keeps the log | Explains + suggests fix commands |
| After install | Reboot, pick Arch or Windows | Adds Windows to GRUB if needed | `ai.sh solve "…"` for later problems |

### The Gemini helper

Set `export GEMINI_API_KEY=...` (free key: https://aistudio.google.com/apikey) in the same terminal before running the scripts. Without a key everything works the same, just without AI.

**What it does**

- **Plan review:** before anything is written, it answers OK or STOP about the plan.
- **Fix mode:** when a step fails (keyring, packages, network, GRUB), it explains the cause and suggests up to 5 commands. Each command is shown first and runs **only if you press `y`** (`n` skips it, `q` stops). It can then read the results and suggest a next step (up to 3 rounds). After that you choose whether to retry the step. Steps that download or configure (keyring, pacstrap, chroot setup, GRUB) retry in place without starting over.
- **Any problem later:** `bash linux/ai.sh solve "no Wi-Fi after first boot"` sends a short system summary and goes through the same suggest → you approve → run flow.
- **Questions:** `bash linux/ai.sh ask "…"` only answers and never runs anything.

**Safety check.** Every suggested command is checked before you're even asked, and blocked commands are never run:

- Only these programs are allowed: disk/system info (`lsblk`, `blkid`, `findmnt`, `df`, `ls`, `cat`, `journalctl`, `dmesg`…), network (`ip`, `ping`, `iwctl`, `nmcli`, `systemctl`…), packages (`pacman`, `pacman-key`, `reflector`), boot (`efibootmgr`, `grub-install`, `grub-mkconfig`, `mkinitcpio`, `os-prober`, `mount`, `umount`). `arch-chroot /mnt <one of these>` is allowed too.
- Always blocked: anything that partitions, formats or wipes (`mkfs`, `fdisk`, `parted`, `dd`, `wipefs`…), deletes or edits files (`rm`, `mv`, `sed`, `>` redirects), reboots, changes passwords, downloads (`curl`, `wget`), runs hidden code (`$(…)`, backticks, `eval`, pipes into a shell), removes packages, or creates/deletes UEFI boot entries.
- File-writing tools may only write their normal file: `grub-mkconfig` → `/boot/grub/grub.cfg`, `reflector` → `/etc/pacman.d/mirrorlist`; nothing may write into the Windows or fallback EFI folders.
- Test it yourself: `bash linux/ai.sh check "mkfs.ext4 /dev/sda1"` → `BLOCKED: …`

**Settings and privacy**

- `export AI_RUN=0` makes it advice only: commands are shown but never offered to run.
- Data sent to Gemini: disk layout, boot entries, the plan, the last 80 log lines of a failed step, and the output of commands you approved. Never passwords.
- Model: `gemini-flash-latest` by default; change it with `export GEMINI_MODEL=...`.

### Fix boot later

Windows Update put Windows first, or GRUB is broken:

```bash
# from inside Arch
sudo bash linux/repair.sh

# from the live USB
curl -fsSLO https://raw.githubusercontent.com/kizo-88/Dualboot/main/linux/bootstrap.sh
bash bootstrap.sh repair
```

---

# Manual guide

This guide matches the layout already on this PC:

| Disk | Partition | Size | What it is |
|---|---|---|---|
| nvme0n1 | p1 | 128M | Microsoft reserved (don't touch) |
| nvme0n1 | p2 | 300M | **EFI System Partition (ESP)**, shared by Windows + Arch, mounted at `/boot/efi` |
| nvme0n1 | p3 | 792G | Windows C: (NTFS) |
| nvme0n1 | p4, p5 | 0.9G + 17.8G | Windows recovery |
| nvme0n1 | p6 | 120G | **Arch root `/` (ext4)** |
| sda | p1, p2 | 465G | Windows Storage Spaces (**don't touch**) |

Bootloader: GRUB 2 (`\EFI\ARCH\grubx64.efi`), os-prober on, Secure Boot off.

---

## 1. What to download

| Item | Where | Why |
|---|---|---|
| Arch ISO (`archlinux-YYYY.MM.DD-x86_64.iso`) | https://archlinux.org/download/ (pick a mirror) | The installer |
| `sha256sums.txt` / `.sig` | Same page | Check the ISO isn't corrupted |
| USB writer: **Rufus** (Windows) or **Ventoy** or **balenaEtcher** | rufus.ie / ventoy.net / etcher.balena.io | Make the bootable USB |
| USB stick ≥ 2 GB | — | Gets wiped |
| (Optional) NVIDIA / Wi-Fi drivers | Installed later with `pacman`, no download needed | — |

Check the ISO on Windows (PowerShell):

```powershell
Get-FileHash .\archlinux-*.iso -Algorithm SHA256
```

Compare against `sha256sums.txt`. On Linux: `sha256sum archlinux-*.iso`.

**Rufus settings:** Partition scheme **GPT**, target **UEFI (non-CSM)**, write in **DD mode** if it asks.

Writing USB from Linux instead (replace `sdX` with the USB, check with `lsblk` — wrong disk = data gone):

```bash
sudo dd if=archlinux-*.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

---

## 2. Prepare Windows (do this first)

1. **Back up** anything important.
2. **BitLocker:** if C: is encrypted, save the recovery key (aka.ms/myrecoverykey) or suspend it: `manage-bde -protectors -disable C:` (admin cmd). Changing boot entries can trigger the recovery prompt.
3. **Turn off Fast Startup** (otherwise NTFS stays locked/hibernated and Linux can't safely touch it):
   Control Panel → Power Options → *Choose what the power buttons do* → *Change settings that are currently unavailable* → untick **Turn on fast startup**.
   Or admin cmd: `powercfg /h off`
4. **Shrink C: to make free space:**
   `Win+X` → **Disk Management** → right-click C: → **Shrink Volume** → enter size in MB (e.g. `122880` = 120 GB). Leave it **Unallocated** — don't format it.
5. **Check the ESP size.** Here it's 300 MB — fine for GRUB because Linux kernels live in `/boot` on the root partition, not on the ESP. (If you use systemd-boot instead, kernels go on the ESP and 300 MB gets tight; then you'd want ≥ 1 GB.)

---

## 3. BIOS / UEFI firmware settings

Enter setup: reboot and spam **F2 / Del** (ASUS/MSI/Gigabyte), **F10** (HP), **F1** (Lenovo), or from Windows: Settings → System → Recovery → **Advanced startup → Restart now → Troubleshoot → Advanced options → UEFI Firmware Settings**.

From Linux you can also do: `systemctl reboot --firmware-setup`

| Setting | Set to | Notes |
|---|---|---|
| Boot Mode | **UEFI** | Not "Legacy" / "Legacy+UEFI" |
| CSM (Compatibility Support Module) | **Disabled** | Forces pure UEFI |
| Secure Boot | **Disabled** | Arch ISO isn't signed. Can be re-enabled later with `sbctl` (see §9) |
| SATA / Storage mode | **AHCI** | If it's **RAID / Intel RST / VMD**, Linux won't see the NVMe. Switching needs Windows prepared first (boot Windows to Safe Mode once: `bcdedit /set {current} safeboot minimal`, switch to AHCI, boot, then `bcdedit /deletevalue {current} safeboot`) |
| Fast Boot (firmware) | **Disabled** | So USB is detected and you can reach the boot menu |
| Boot order | USB first (for install), later **Arch/GRUB** first | Or use one-time boot menu: **F8 / F11 / F12 / Esc** |
| TPM / fTPM / PTT | Leave on | Windows 11 needs it |

Save & exit (usually **F10**), boot the USB, choose **"Arch Linux install medium (x86_64, UEFI)"**.

---

## 4. Install Arch (live USB)

### 4.1 Basics

```bash
# confirm UEFI mode — must print 64 (or 32)
cat /sys/firmware/efi/fw_platform_size

# keyboard layout (default US); list: localectl list-keymaps
loadkeys us

# internet — Ethernet works automatically. Wi-Fi:
iwctl
#   device list
#   station wlan0 scan
#   station wlan0 get-networks
#   station wlan0 connect "WIFI_NAME"
#   exit
ping -c 3 archlinux.org

timedatectl set-ntp true
```

### 4.2 Partition — use the unallocated space only

```bash
lsblk -f          # identify disks. Here: nvme0n1 = Windows+Arch disk
cfdisk /dev/nvme0n1
```

In `cfdisk`: select **Free space** → **New** → size (e.g. `120G` or all) → **Type: Linux filesystem** → **Write** → type `yes` → **Quit**.
Do **not** delete or create a new EFI partition — reuse the Windows one (`nvme0n1p2`).

Optional swap: make a second partition of type "Linux swap", or use a swapfile / zram later (simpler).

### 4.3 Format and mount

```bash
mkfs.ext4 /dev/nvme0n1p6          # NEW Linux partition only!
mount /dev/nvme0n1p6 /mnt

mkdir -p /mnt/boot/efi
mount /dev/nvme0n1p2 /mnt/boot/efi   # existing Windows ESP — DO NOT format it
```

### 4.4 Install base system

```bash
pacstrap -K /mnt base linux linux-firmware intel-ucode \
  base-devel networkmanager sudo nano vim git \
  grub efibootmgr os-prober ntfs-3g dosfstools mtools
# AMD CPU: use amd-ucode instead of intel-ucode

genfstab -U /mnt >> /mnt/etc/fstab
cat /mnt/etc/fstab     # check / and /boot/efi are listed
```

### 4.5 Configure inside the new system

```bash
arch-chroot /mnt

# time zone (example) + clock
ln -sf /usr/share/zoneinfo/Asia/Kuala_Lumpur /etc/localtime
hwclock --systohc

# locale
sed -i 's/^#en_US.UTF-8/en_US.UTF-8/' /etc/locale.gen
locale-gen
echo "LANG=en_US.UTF-8" > /etc/locale.conf
echo "KEYMAP=us" > /etc/vconsole.conf

# hostname
echo "archpc" > /etc/hostname

# passwords + user
passwd
useradd -m -G wheel -s /bin/bash yourname
passwd yourname
EDITOR=nano visudo        # uncomment:  %wheel ALL=(ALL:ALL) ALL

systemctl enable NetworkManager
```

### 4.6 Install GRUB with Windows detection

```bash
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=Arch

# enable os-prober so Windows appears in the menu
nano /etc/default/grub
```

Set these lines in `/etc/default/grub`:

```
GRUB_DEFAULT=0
GRUB_TIMEOUT=10
GRUB_TIMEOUT_STYLE=menu
GRUB_CMDLINE_LINUX_DEFAULT="loglevel=3 quiet"
GRUB_DISABLE_OS_PROBER=false
# optional: remember last chosen OS
#GRUB_DEFAULT=saved
#GRUB_SAVEDEFAULT=true
```

```bash
grub-mkconfig -o /boot/grub/grub.cfg
# should print: "Found Windows Boot Manager on /dev/nvme0n1p2@/EFI/Microsoft/Boot/bootmgfw.efi"
# (inside chroot it sometimes misses Windows — just re-run this after first boot)

exit
umount -R /mnt
reboot      # pull the USB out
```

---

## 5. UEFI boot entries (efibootmgr)

```bash
efibootmgr                          # list entries + BootOrder
sudo efibootmgr -o 0002,0000        # Arch first, then Windows (use your numbers)
sudo efibootmgr -n 0000             # boot Windows ONCE next reboot
sudo efibootmgr -t 3                # firmware menu timeout (seconds)

# re-create the Arch entry if firmware/Windows deleted it
sudo efibootmgr --create --disk /dev/nvme0n1 --part 2 \
  --label "Arch" --loader '\EFI\Arch\grubx64.efi'

# delete a dead entry
sudo efibootmgr -b 000X -B
```

Current state on this PC: `BootOrder: 0002 (Arch), 0000 (Windows Boot Manager)` ✓

---

## 6. After first boot

```bash
sudo pacman -Syu
sudo grub-mkconfig -o /boot/grub/grub.cfg     # re-detect Windows

# desktop (pick one)
sudo pacman -S plasma-meta sddm konsole dolphin && sudo systemctl enable sddm
# or
sudo pacman -S gnome gdm && sudo systemctl enable gdm

# NVIDIA (RTX 20xx and newer)
sudo pacman -S nvidia-open nvidia-utils lib32-nvidia-utils   # lib32 needs [multilib] in /etc/pacman.conf
# then add  nvidia_drm.modeset=1  to GRUB_CMDLINE_LINUX_DEFAULT and run grub-mkconfig

# audio, bluetooth
sudo pacman -S pipewire pipewire-pulse wireplumber bluez bluez-utils
sudo systemctl enable --now bluetooth

# AUR helper (yay)
git clone https://aur.archlinux.org/yay.git && cd yay && makepkg -si
```

### Fix Windows clock being wrong after using Linux

Linux stores hardware clock in UTC, Windows in local time. Easiest fix — make Windows use UTC (admin cmd in Windows):

```cmd
reg add "HKLM\SYSTEM\CurrentControlSet\Control\TimeZoneInformation" /v RealTimeIsUniversal /t REG_DWORD /d 1 /f
```

(Alternative on Linux side: `sudo timedatectl set-local-rtc 1`, not recommended.)

### Access Windows drive from Arch

```bash
sudo mkdir -p /mnt/windows
sudo mount -t ntfs3 /dev/nvme0n1p3 /mnt/windows        # read-write (kernel driver)
# fails with "hibernated" → Fast Startup is still on in Windows
```

Auto-mount (add to `/etc/fstab`; get UUID with `lsblk -f`):

```
UUID=XXXXXXXXXXXXXXXX  /mnt/windows  ntfs3  rw,uid=1000,gid=1000,nofail  0 0
```

The `sda` Storage Spaces disk can't be mounted from Linux — leave it alone.

---

## 7. Troubleshooting

| Problem | Fix |
|---|---|
| Boots straight to Windows, no GRUB | Windows Update reset boot order → `sudo efibootmgr -o <Arch>,<Windows>` or fix in BIOS boot order. If Arch entry vanished, recreate it (§5) |
| GRUB shows no Windows entry | `GRUB_DISABLE_OS_PROBER=false`, `os-prober` + `ntfs-3g` installed, then `sudo grub-mkconfig -o /boot/grub/grub.cfg` |
| GRUB broken / "grub rescue>" | Boot live USB, then repair (below) |
| USB not booting | Secure Boot still on, CSM on, or USB written in wrong mode |
| NVMe not visible in installer | SATA mode is RAID/RST/VMD → AHCI (see §3) |
| BitLocker recovery screen | Enter recovery key; then suspend/resume BitLocker in Windows |
| Black screen with NVIDIA | At GRUB press `e`, add `nomodeset` to the `linux` line, boot, install drivers |

**Repair GRUB from live USB:**

```bash
mount /dev/nvme0n1p6 /mnt
mount /dev/nvme0n1p2 /mnt/boot/efi
arch-chroot /mnt
grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=Arch
grub-mkconfig -o /boot/grub/grub.cfg
exit && umount -R /mnt && reboot
```

---

## 8. Removing Arch later (go back to Windows only)

1. `sudo efibootmgr -o 0000` (Windows first), reboot into Windows.
2. Admin cmd: `diskpart` → `list disk` → `select disk 0` → `list vol` → assign letter to the EFI (FAT32) vol: `select vol N` → `assign letter=Z` → exit, then `rmdir /s Z:\EFI\Arch`.
3. Disk Management → delete the Linux partition → extend C:.
4. `bcdedit /enum firmware` to confirm, or remove the dead entry from BIOS.

---

## 9. (Optional) Re-enable Secure Boot with your own keys

```bash
sudo pacman -S sbctl
sbctl status                 # firmware must be in "Setup Mode" (clear keys in BIOS first)
sudo grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=Arch \
  --modules="tpm" --disable-shim-lock
sudo sbctl create-keys
sudo sbctl enroll-keys -m    # -m keeps Microsoft keys so Windows still boots
sudo sbctl sign -s /boot/efi/EFI/Arch/grubx64.efi
sudo sbctl sign -s /boot/vmlinuz-linux
sudo sbctl verify
```

Reboot → enable Secure Boot in BIOS. `sbctl` re-signs automatically on kernel updates via its pacman hook.

---

## Quick reference

```
Check UEFI:        cat /sys/firmware/efi/fw_platform_size
Disks:             lsblk -f
Boot entries:      efibootmgr
Regenerate menu:   sudo grub-mkconfig -o /boot/grub/grub.cfg
Go to BIOS:        systemctl reboot --firmware-setup
Boot Windows once: sudo efibootmgr -n 0000 && reboot
Update system:     sudo pacman -Syu
```
