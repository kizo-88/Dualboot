# Arch Linux + Windows Dual Boot: the complete A–Z tutorial

This tutorial follows every step of putting Arch Linux next to Windows on one UEFI PC, in order, from the downloads to the first boot. It also covers the problems we hit while building and testing this project (and how each was fixed), and the errors you are most likely to see, with the fix for each.

Other formats: the [Word version](tutorial/Dualboot-AZ-Tutorial.docx), the [slides](README.md#slides) and the [video](tutorial/dualboot-tutorial.mp4).

![The A–Z roadmap](tutorial/slides/04-atoz.png)

| Part | What it covers |
|---|---|
| [A](#a-what-you-end-up-with) | What you end up with |
| [B](#b-before-you-start) | Before you start: checklist and backup |
| [C](#c-downloads) | Downloads |
| [D](#d-prepare-windows) | Prepare Windows |
| [E](#e-bios--uefi-settings) | BIOS / UEFI settings |
| [F](#f-boot-the-live-usb) | Boot the live USB |
| [G](#g-network-and-the-gemini-key) | Network and the Gemini key |
| [H](#h-dry-run-read-the-plan) | Dry run: read the plan |
| [I](#i-install) | Install |
| [J](#j-first-boot) | First boot |
| [K](#k-after-the-install) | After the install |
| [L](#l-the-gemini-helper) | The Gemini helper |
| [M](#m-repair-after-a-windows-update) | Repair after a Windows update |
| [N](#n-problems-we-found-while-building-this-and-the-fixes) | Problems we found while building this, and the fixes |
| [O](#o-errors-you-may-hit-and-how-to-solve-them) | Errors you may hit, and how to solve them |
| [P](#p-removing-arch-later) | Removing Arch later |
| [Q](#q-quick-reference) | Quick reference |

---

## A. What you end up with

![The whole flow](tutorial/slides/02-flow.png)

- Windows stays exactly as it is, on its own partition.
- Arch Linux gets a new ext4 partition made from free space you take from Windows.
- Both use the **same EFI system partition** (the small FAT32 one Windows already has). Arch only adds a folder `\EFI\GRUB` to it.
- When the PC starts, the **GRUB menu** lets you pick Arch Linux or Windows Boot Manager.

The example layout below is the PC this project was built on. Your sizes will differ.

| Partition | Size | Contents | Touched? |
|---|---|---|---|
| nvme0n1p1 | 16 MB | Microsoft reserved | No |
| nvme0n1p2 | 300 MB | EFI system partition (FAT32) | Only a folder is added |
| nvme0n1p3 | 792 GB | Windows C: (NTFS) | Shrunk once, in Windows |
| nvme0n1p4, p5 | ~1 GB | Windows recovery | No |
| nvme0n1p6 | 120 GB | **Arch Linux root (ext4)** | Created new |

### Who does what

![Who does what](tutorial/slides/03-roles.png)

| You | The scripts | Gemini (optional) |
|---|---|---|
| Change BIOS settings, pick the USB in the boot menu, type passwords, type `yes`, approve each AI command with `y` | Shrink C:, download and verify the ISO, make the USB, partition, install, set up GRUB and the boot order | Reviews the plan, explains errors, suggests fix commands that run only after you approve |

---

## B. Before you start

**Time:** about 1 hour, most of it downloads and the package install.

**Checklist**

- [ ] A USB stick of 2 GB or more. **It will be erased.**
- [ ] Internet. Ethernet is easiest; Wi-Fi works too.
- [ ] Windows 10 or 11 installed in **UEFI** mode on a **GPT** disk (prep.ps1 checks this).
- [ ] At least **30 GB** free on C:. 100 GB or more is better.
- [ ] Your **BitLocker recovery key**, if the drive is encrypted. Get it from <https://aka.ms/myrecoverykey> and write it down. You may need it after changing BIOS settings.
- [ ] A **backup** of anything important. Partitioning is safe when done right, but a backup costs nothing.
- [ ] Optional: a free Gemini API key from <https://aistudio.google.com/apikey>.

**Check the boot mode now (Windows):** press `Win+R`, type `msinfo32`, look at **BIOS Mode**. It must say **UEFI**. If it says *Legacy*, stop: this tutorial does not cover converting a Legacy install.

---

## C. Downloads

![What you need](tutorial/slides/05-downloads.png)

| What | Where | Needed for |
|---|---|---|
| This repository | Code › Download ZIP on GitHub, or `git clone` | The scripts |
| Arch Linux ISO | <https://archlinux.org/download/> | The live USB (prep.ps1 downloads it for you) |
| Ventoy | <https://www.ventoy.net/> | Makes the USB bootable (prep.ps1 downloads it) |
| Gemini key (optional) | <https://aistudio.google.com/apikey> | The AI helper |

If you do it by hand instead of with prep.ps1, verify the ISO in PowerShell and compare it with `sha256sums.txt` from the same mirror:

```powershell
Get-FileHash .\archlinux-x86_64.iso -Algorithm SHA256
```

> **Private repository:** the one-line `curl … bootstrap.sh` download in part G only works if the GitHub repository is **public**. If you keep it private, copy the `linux/` folder onto the Ventoy USB as well (see [O, "curl: (22) 404"](#o-errors-you-may-hit-and-how-to-solve-them)).

---

## D. Prepare Windows

![Step 1: prepare Windows](tutorial/slides/06-prep.png)

### D1. Automatic (recommended)

Open **PowerShell as Administrator** in the repository folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\windows\prep.ps1 -DryRun        # shows what it would do, changes nothing
powershell -ExecutionPolicy Bypass -File .\windows\prep.ps1 -ShrinkGB 120  # the real run, asks before each change
```

What it does, in order:

1. Checks UEFI, GPT, Secure Boot state, RAID/RST storage, BitLocker. Offers to suspend BitLocker for one reboot.
2. Turns off **Fast Startup** and hibernation (`powercfg /h off`). Fast Startup leaves the NTFS partition "half-closed" and can hide the boot menu.
3. Sets Windows to keep the hardware clock in **UTC** (`RealTimeIsUniversal=1`), so the clock is right in both systems.
4. Shrinks C: by `-ShrinkGB` gigabytes, leaving the space **unallocated**.
5. Downloads the Arch ISO and checks its SHA256.
6. Downloads Ventoy (checksum verified), and after you type `ERASE`, installs it on the USB and copies the ISO.
7. Shows the BIOS checklist and offers to reboot straight into the BIOS.

Useful options: `-UsbDiskNumber N`, `-SkipShrink`, `-SkipDownload`, `-SkipUsb`, `-DownloadDir PATH`.

### D2. Manual (if you prefer)

1. **Fast Startup off:** Control Panel › Power Options › *Choose what the power buttons do* › *Change settings that are currently unavailable* › untick **Turn on fast startup**. Or, as admin: `powercfg /h off`.
2. **UTC clock:** as admin:
   ```powershell
   reg add "HKLM\SYSTEM\CurrentControlSet\Control\TimeZoneInformation" /v RealTimeIsUniversal /t REG_DWORD /d 1 /f
   ```
3. **BitLocker:** `manage-bde -status`. If it is on, save the key, then `manage-bde -protectors -disable C: -RebootCount 1`.
4. **Shrink C:** `Win+X` › Disk Management › right-click C: › **Shrink Volume** › enter the size in MB (120 GB = 122880). **Do not** create a new volume in the free space; leave it *Unallocated*.
5. **USB:** install Ventoy on the stick, then copy the Arch ISO onto it. (Rufus in GPT/UEFI mode also works.)

---

## E. BIOS / UEFI settings

![Step 2: BIOS settings](tutorial/slides/07-bios.png)

This is the one part no script can do. Restart and press the setup key while the logo shows (usually `Del` or `F2`; on MSI boards `Del`). Or from Windows: Settings › System › Recovery › Advanced startup › Restart now › Troubleshoot › UEFI Firmware Settings.

| Setting | Set to | Why |
|---|---|---|
| Boot mode / CSM | **UEFI only, CSM disabled** | GRUB is installed in UEFI mode; Windows is UEFI |
| Secure Boot | **Disabled** | The Arch ISO isn't signed for Secure Boot. You can turn it on later with `sbctl` |
| SATA / storage mode | **AHCI** (not RAID, RST, Optane or VMD) | Linux can't see the NVMe drive behind Intel RST/VMD |
| Fast Boot | Disabled | Lets the USB and boot menu keys work |
| TPM / fTPM | Leave as is | Changing it can trigger the BitLocker key prompt |

> **Warning:** if Windows was installed with RAID/RST mode, switching to AHCI can make Windows fail to boot (INACCESSIBLE_BOOT_DEVICE). Fix that first: in Windows, as admin, run `bcdedit /set {current} safeboot minimal`, reboot into the BIOS, switch to AHCI, boot Windows (it starts in Safe Mode), then run `bcdedit /deletevalue {current} safeboot` and reboot.

Save and exit (usually `F10`).

---

## F. Boot the live USB

![Step 3: start the live USB](tutorial/slides/08-usb.png)

1. Restart and press the **boot menu key**: MSI `F11`, ASUS `F8`, Gigabyte `F12`, Dell `F12`, HP `F9`, Lenovo `F12`, Acer `F12`.
2. Pick the entry that starts with **`UEFI:`** and names your USB. Not the one without "UEFI".
3. In Ventoy, pick `archlinux-…-x86_64.iso`, then **Boot in normal mode**.
4. At the Arch menu choose **Arch Linux install medium (x86_64, UEFI)**.
5. After about 30 s you get a root prompt: `root@archiso ~ #`.

---

## G. Network and the Gemini key

![Step 4: start the installer](tutorial/slides/09-live.png)

**Ethernet:** nothing to do. **Wi-Fi:**

```bash
iwctl
[iwd]# device list                     # your Wi-Fi device, usually wlan0
[iwd]# station wlan0 scan
[iwd]# station wlan0 get-networks
[iwd]# station wlan0 connect "WIFI_NAME"   # asks for the Wi-Fi password
[iwd]# exit
ping -c 3 archlinux.org                # must get replies
```

**Optional Gemini key:** type it in this same terminal. It stays in memory only and is never written to disk:

```bash
export GEMINI_API_KEY=AIza...your_key...
```

**Download the scripts:**

```bash
curl -fsSLO https://raw.githubusercontent.com/kizo-88/Dualboot/main/linux/bootstrap.sh
```

Small font? `setfont ter-132b` makes it bigger. Non-US keyboard? `loadkeys de` (or `fr`, `uk`, …).

---

## H. Dry run: read the plan

![Step 5: read the plan](tutorial/slides/10-dryrun.png)

```bash
bash bootstrap.sh --dry-run
```

This asks for the hostname, user name and time zone, then prints the plan and **changes nothing**. Check:

- **Disk** is the one Windows is on (for example `/dev/nvme0n1`), not the USB and not a data disk.
- **Free space** is roughly what you shrank (for example 120 GiB).
- **EFI partition** line says `NOT formatted`.
- **GPU** driver matches your card (`nvidia-open` for NVIDIA).

If Gemini is set up, it reads the plan and points out anything odd.

To skip the questions, copy `linux/config.env.example` to `linux/config.env`, fill it in, and pass `--config linux/config.env`. Never put your Gemini key in that file.

---

## I. Install

![Step 6: run it for real](tutorial/slides/11-install.png)

```bash
bash bootstrap.sh
```

1. Answer the same questions.
2. Type the **root password** and the **user password** (nothing shows while you type).
3. Read the plan again and type **`yes`**. Nothing is written before this.
4. Wait 10–30 minutes. The installer:
   - saves a backup of the partition table (`sfdisk --dump`),
   - creates **one new partition** in the free space and formats it ext4,
   - mounts the existing EFI partition at `/boot/efi` without formatting it,
   - runs `pacstrap` (base, kernel, firmware, microcode, NetworkManager, desktop, NVIDIA if found),
   - sets locale, time zone, hostname, users, sudo, zram swap,
   - installs GRUB with **os-prober** so Windows shows in the menu,
   - puts Arch first in the UEFI boot order.
5. When it says **done**, remove the USB and reboot.

![Safety built in](tutorial/slides/12-safety.png)

If a step fails, the installer stops, shows the error, asks Gemini for a fix (if you set a key) and offers to retry. The full log is in `/tmp/dualboot-install.log` and is copied to `/root` on the new system.

---

## J. First boot

![First boot](tutorial/slides/15-firstboot.png)

1. The **GRUB menu** shows: *Arch Linux*, *Advanced options*, *Windows Boot Manager*, *UEFI Firmware Settings*.
2. Pick Arch. Log in with your user name and password.
3. Check that Windows also starts from the menu at least once.
4. If Windows is **missing** from the menu, it is added automatically on the first boot. You can also do it yourself:
   ```bash
   sudo grub-mkconfig -o /boot/grub/grub.cfg
   ```

---

## K. After the install

```bash
sudo pacman -Syu                     # update everything (Arch uses pacman, not apt)
sudo pacman -S firefox git base-devel less   # common extras
nmcli device wifi connect "WIFI_NAME" --ask  # Wi-Fi from the terminal
timedatectl                          # check the clock and time zone
```

**apt vs pacman** (the most common question):

| Debian/Ubuntu | Arch |
|---|---|
| `sudo apt update && sudo apt upgrade` | `sudo pacman -Syu` |
| `sudo apt install NAME` | `sudo pacman -S NAME` |
| `sudo apt remove NAME` | `sudo pacman -Rns NAME` |
| `apt search NAME` | `pacman -Ss NAME` |
| AUR packages | `yay -S NAME` (install yay first) |

**AUR helper (yay):**

```bash
sudo pacman -S --needed git base-devel
git clone https://aur.archlinux.org/yay-bin.git && cd yay-bin && makepkg -si
```

**Optional, Secure Boot back on:** install `sbctl`, put the firmware in *Setup Mode*, then `sudo sbctl create-keys && sudo sbctl enroll-keys -m && sudo sbctl sign -s /boot/efi/EFI/GRUB/grubx64.efi` and sign the kernel too. See the manual guide in the README for the full steps.

---

## L. The Gemini helper

![The Gemini helper](tutorial/slides/13-gemini.png)

`linux/ai.sh` talks to Google's Gemini API. It is optional; everything works without it.

| Command | What it does |
|---|---|
| `ai.sh review` | Reviews the install plan (called automatically before you type `yes`) |
| `ai.sh fix CMD RC LOG` | Called automatically when a step fails; suggests fix commands |
| `ai.sh solve "problem"` | You describe a problem in words; it investigates and suggests commands |
| `ai.sh ask "question"` | Plain question and answer |
| `ai.sh explain` | Explains the last part of the log |
| `ai.sh check "cmd"` | Shows whether the safety filter would allow a command |

![Fix mode](tutorial/slides/14-fixmode.png)

**Safety:** a suggested command runs only after you press `y`. It also has to pass a filter: only read-only tools and a short list of repair tools (`pacman`, `grub-install`, `grub-mkconfig`, `mkinitcpio`, `mount`, …) are allowed. Anything that formats, deletes partitions, changes the EFI boot entries or reboots is blocked even if you press `y`. Set `AI_RUN=0` to get advice only, with no commands run at all.

**Privacy:** what is sent is the error, the last lines of the log, and the disk layout (`lsblk`). Not your passwords or the key itself in any log.

---

## M. Repair after a Windows update

![Fixing the boot menu](tutorial/slides/16-repair.png)

A big Windows update sometimes puts *Windows Boot Manager* back to first place, so the PC skips GRUB.

**From the installed Arch** (if you can still pick it in the BIOS boot menu, `F11`):

```bash
sudo bash linux/repair.sh
```

**From the live USB** (if Arch won't start at all):

```bash
curl -fsSLO https://raw.githubusercontent.com/kizo-88/Dualboot/main/linux/bootstrap.sh
bash bootstrap.sh repair
```

repair.sh finds the Arch partition, mounts it, reinstalls GRUB, re-detects Windows and puts Arch first in the boot order again.

---

## N. Problems we found while building this, and the fixes

![Problems we found, and the fixes](tutorial/slides/18-problems.png)

These are real issues found while writing and testing these scripts and this repository. Each one is already fixed in the code; they are listed so you know why the scripts work the way they do.

| # | Problem | What we saw | Fix |
|---|---|---|---|
| 1 | Cloning the repo over HTTPS failed | `git clone https://…` stopped asking for a user name and password | Cloned with SSH instead: `git clone git@github.com:kizo-88/Dualboot.git` (the SSH key was already on GitHub) |
| 2 | No git identity set | `git commit` refused: *Please tell me who you are* | Set a name and the GitHub **noreply** e-mail for this repository only, so no private e-mail ends up in the history |
| 3 | The README's repair command would have started the installer | The live-USB repair line ran `bootstrap.sh`, which always started `install.sh` | Added a `repair` argument: `bash bootstrap.sh repair` runs `repair.sh` |
| 4 | Sizes printed as "GB" were really GiB | 120 GiB shown as "120G"; `numfmt` rounding made it look smaller than planned | Show sizes as GiB/MiB (`--to=iec-i`, round to nearest) |
| 5 | The "is /mnt in use" check came too late | If `/mnt` was busy, the installer stopped **after** creating the partition, leaving a half-made one | Moved the check to the start (preflight), before anything is written |
| 6 | Partition type check failed by letter case | `sfdisk` printed the type GUID in capitals; the script compared it in lower case | The comparison now ignores case |
| 7 | The AI safety filter blocked good commands | `grub-install` matched a rule for the word *install*; `pacman -S python` was blocked too | Changed to an **allowlist** of tools, plus specific rules for where a command may write (`grub-mkconfig` only to `/boot/grub/grub.cfg`, no output into the EFI folder of Windows, etc.) |
| 8 | Video frames had text cut off | The browser added its default margins to headings and paragraphs, so slides overflowed | Added a small reset style so the render matches the slide viewer |
| 9 | `curl … bootstrap.sh` returned 404 | The GitHub repository is **private**, so `raw.githubusercontent.com` can't serve it without login | Make the repository public, or copy `linux/` onto the USB (see part O) |
| 10 | `GRUB_TIMEOUT` set twice | `/etc/default/grub` on the test PC had `GRUB_TIMEOUT=5` and later `GRUB_TIMEOUT=10`; the last one wins | The installer's `set_grub` rewrites every matching line with the same value, so there is no conflict. To clean up by hand: delete the extra line, then `sudo grub-mkconfig -o /boot/grub/grub.cfg` |
| 11 | `apt: command not found` | Ran `sudo apt update` on Arch | Arch uses **pacman**: `sudo pacman -Syu` (see the table in part K) |
| 12 | `yay` failed at "Diffs to show" | `less: command not found` | `sudo pacman -S less` (yay uses `less` to show the PKGBUILD diff) |

How we tested before publishing:

- Every shell script passes `bash -n` (syntax check).
- The partitioning code was run on a **4 GB disk image** with a Windows-like layout: the new partition landed exactly in the free gap and no other partition moved.
- The boot-order code was tested with a fake `efibootmgr`.
- The AI helper was tested with a fake Gemini server: about 50 commands through the safety filter (all dangerous ones blocked), and the full fix → approve → retry loop.
- Not tested on real hardware by us end to end: the full install, `prep.ps1` (needs real Windows), and the live Gemini API. **Use the dry runs.**

---

## O. Errors you may hit, and how to solve them

Grouped by stage. Search this page (`Ctrl+F`) for the exact text you see.

![Errors before the install](tutorial/slides/19-errors1.png)

![Errors during and after the install](tutorial/slides/20-errors2.png)

### O1. In Windows (prep.ps1)

| Error / symptom | Cause | Solution |
|---|---|---|
| *running scripts is disabled on this system* | PowerShell execution policy | Start it as shown: `powershell -ExecutionPolicy Bypass -File .\windows\prep.ps1` |
| *The script requires elevation* / *Access denied* | Not run as Administrator | Right-click PowerShell › **Run as administrator** |
| *BIOS mode is Legacy* | Windows installed in Legacy/MBR mode | Not covered here. Convert with `mbr2gpt /convert /allowFullOS` (back up first), then switch the BIOS to UEFI |
| Shrink gives much less space than asked | Unmovable files (page file, hibernation, restore points) at the end of C: | Turn off hibernation (`powercfg /h off`), System Restore and the page file temporarily, reboot, shrink again, turn them back on |
| ISO hash does not match | Broken download or bad mirror | Delete the ISO and run again, or use `-Mirror` with another mirror |
| USB disk not listed | Card reader or USB hub | Plug it directly into the PC; pass `-UsbDiskNumber N` from `Get-Disk` |

### O2. BIOS and booting the USB

| Error / symptom | Cause | Solution |
|---|---|---|
| USB not in the boot menu | CSM/Legacy only, or Fast Boot skips USB | CSM off, Fast Boot off; use a USB 2.0 port; recreate the USB |
| *Secure Boot Violation* / *Verification failed* | Secure Boot on | Disable Secure Boot. Ventoy may ask to enroll its key: choose disable instead |
| Black screen right after choosing Arch | Graphics driver problem (often NVIDIA) | At the Arch menu press `e` (or `Tab`), add `nomodeset` to the line, `Enter` |
| Stuck at *Loading initial ramdisk* | Same as above, or a bad USB | `nomodeset`; recreate the USB; try another port |
| Windows asks for the **BitLocker recovery key** | BIOS change seen as tampering | Enter the key from <https://aka.ms/myrecoverykey>. Next time suspend BitLocker first |
| Windows won't boot after switching to AHCI (INACCESSIBLE_BOOT_DEVICE) | Windows installed in RAID/RST mode | Switch back to RAID, then follow the Safe Mode trick in part E |

### O3. Live USB and network

| Error / symptom | Cause | Solution |
|---|---|---|
| `ping: archlinux.org: Temporary failure in name resolution` | No network | Ethernet cable, or `iwctl` (part G). Check `ip link` |
| `iwctl`: *No devices* / `wlan0` missing | Wi-Fi blocked or no driver | `rfkill unblock all`; some Broadcom/Realtek cards need Ethernet or a phone USB tether first |
| `curl: (22) The requested URL returned error: 404` | Repository private or wrong URL | Make the repo public. Or: copy `linux/` onto the Ventoy USB, then `mkdir /usb && mount /dev/sdX1 /usb && cp -r /usb/linux /root/ && cd /root/linux && bash install.sh` (find `sdX1` with `lsblk`) |
| `curl: (6) Could not resolve host` | DNS not ready yet | Wait 10 s and retry; `ping archlinux.org` first |
| *Not booted in UEFI mode* | USB started in Legacy mode | Reboot and pick the `UEFI:` USB entry; turn CSM off |

### O4. During the install

| Error / symptom | Cause | Solution |
|---|---|---|
| *Largest free space on … is only … ; need at least 30 GiB* | C: not shrunk, or the space was formatted in Windows | Shrink C: and leave it **Unallocated**. If you made a volume there, delete only that new volume in Disk Management |
| *No EFI partition with Windows Boot Manager found* | Storage in RAID/VMD, or Windows on another disk | Switch to AHCI; or set `TARGET_DISK=/dev/…` in `config.env` |
| *The EFI partition has only N MB free; GRUB needs about 10 MB* | Small 100 MB ESP full of old files | In Windows (admin): `mountvol S: /s`, delete old vendor folders under `S:\EFI` (not `Microsoft` or `Boot`), `mountvol S: /d` |
| `error: … signature from "…" is unknown trust` / *invalid or corrupted package (PGP signature)* | Old keyring on the ISO | The installer refreshes it; if it still fails: `pacman -Sy archlinux-keyring` then retry. A newer ISO also fixes it |
| `error: failed retrieving file … ` / *download timeout* | Slow or broken mirror | `reflector --country YOUR_COUNTRY --latest 10 --sort rate --save /etc/pacman.d/mirrorlist`, then retry |
| *target not found: …* | Package renamed or typo in `EXTRA_PACKAGES` | Check the name with `pacman -Ss NAME`; fix `config.env` |
| `grub-install: error: EFI variables are not supported on this machine` | Booted the USB in Legacy mode | Reboot with the `UEFI:` entry |
| `grub-install: error: cannot find EFI directory` | ESP not mounted at `/boot/efi` | Run `repair.sh`; it mounts it for you |
| *mount: /mnt: target is busy* | Something left mounted from an earlier try | `umount -R /mnt`, then run again |
| Failed after the partition was created | Any error above | The installer prints the new partition's name. Delete only **that** partition in `cfdisk`, then run again. Or keep it: the installer only uses free space, so delete it first |

### O5. After the install

| Error / symptom | Cause | Solution |
|---|---|---|
| PC goes straight to Windows | Boot order changed (often by a Windows update) | BIOS: put **GRUB / Arch Linux** first, or run `repair.sh` (part M) |
| Windows missing from the GRUB menu | os-prober didn't see it inside the installer | `sudo grub-mkconfig -o /boot/grub/grub.cfg` (needs `os-prober` installed and `GRUB_DISABLE_OS_PROBER=false`) |
| `grub rescue>` prompt | GRUB can't find its files (partition moved or deleted) | Boot the live USB and run `bash bootstrap.sh repair` |
| Black screen / no login screen (NVIDIA) | Driver or modeset problem | At GRUB press `e`, add `nomodeset`, boot, then `sudo pacman -S nvidia-open nvidia-utils` and `sudo mkinitcpio -P` |
| Clock wrong in Windows (hours off) | Windows using local time | Run the `RealTimeIsUniversal` command from part D2 |
| Windows drive read-only in Linux / *The disk contains an unclean file system* | Fast Startup or hibernation still on | In Windows: `powercfg /h off`, shut down fully (Shift + Shut down) |
| No Wi-Fi after the first boot | NetworkManager not connected yet | `nmcli device wifi connect "NAME" --ask` |
| `sudo: apt: command not found` | Arch uses pacman | `sudo pacman -Syu` (part K) |
| `yay`: `less: command not found` | `less` not installed | `sudo pacman -S less` |
| `error: failed to commit transaction (conflicting files)` during update | A file left by a manual install | Read which file; remove it only if no package owns it (`pacman -Qo FILE`) |
| `error: … could not lock database` | Another pacman running, or a crash | Wait; if none is running: `sudo rm /var/lib/pacman/db.lck` |

### O6. Gemini helper

| Error / symptom | Cause | Solution |
|---|---|---|
| *GEMINI_API_KEY is not set* | Key not exported in this terminal | `export GEMINI_API_KEY=...` in the same terminal, then run again |
| HTTP **400** *API key not valid* | Typo or deleted key | Copy the key again from AI Studio |
| HTTP **403** *permission denied* | API not enabled for the key's project, or region blocked | Create a new key in AI Studio |
| HTTP **429** *quota exceeded* | Free tier limit | Wait a minute, or use `GEMINI_MODEL=` with a lighter model |
| HTTP **404** *model not found* | Model name changed | Set `GEMINI_MODEL` to a current model name from AI Studio |
| `BLOCKED: …` next to a suggested command | The suggested command is not allowed | Expected. Read the advice and run what you understand yourself, or run with `AI_RUN=0` |

---

## P. Removing Arch later

1. Boot Windows.
2. As admin: `bcdedit /set {fwbootmgr} displayorder {bootmgr} /addfirst` (Windows first).
3. Remove GRUB's folder from the EFI partition: `mountvol S: /s`, then `rmdir /s S:\EFI\GRUB`, then `mountvol S: /d`.
4. Disk Management › delete the Arch partition › right-click C: › **Extend Volume**.
5. Optional: remove the leftover boot entry in the BIOS boot menu.

---

## Q. Quick reference

![Quick reference](tutorial/slides/21-end.png)

```bash
# Live USB
iwctl                                   # Wi-Fi
export GEMINI_API_KEY=...               # optional
curl -fsSLO https://raw.githubusercontent.com/kizo-88/Dualboot/main/linux/bootstrap.sh
bash bootstrap.sh --dry-run             # plan only
bash bootstrap.sh                       # install
bash bootstrap.sh repair                # fix boot

# Installed Arch
sudo pacman -Syu                        # update
sudo grub-mkconfig -o /boot/grub/grub.cfg   # rebuild the GRUB menu
sudo bash linux/repair.sh               # reinstall GRUB + boot order
efibootmgr                              # show the UEFI boot order
lsblk -f                                # show disks and partitions
```

Logs: `/tmp/dualboot-install.log`, `/tmp/dualboot-repair.log` (copied to `/root` on the installed system).
