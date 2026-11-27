#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Prepares Windows for an Arch Linux dual boot (UEFI).

.DESCRIPTION
    Each step asks before changing anything:
      1. Checks UEFI mode, Secure Boot, BitLocker and RAID/VMD storage mode
      2. Turns off Fast Startup + hibernation and makes Windows keep the clock in UTC
      3. Shrinks C: to leave unallocated space for Linux
      4. Downloads the latest Arch ISO and checks its SHA256
      5. Makes a bootable Ventoy USB and copies the ISO onto it
      6. Reboots into the UEFI firmware (BIOS) settings

.PARAMETER ShrinkGB
    How much space to take from C: for Linux. Default 120.
.PARAMETER UsbDiskNumber
    Disk number of the USB stick to erase (see Get-Disk). Asked if not given.
.PARAMETER DownloadDir
    Where the ISO and Ventoy go. Default: Downloads\dualboot
.PARAMETER DryRun
    Only show what would be done; change nothing.

.EXAMPLE
    # In an Administrator PowerShell, inside the repo folder:
    powershell -ExecutionPolicy Bypass -File .\windows\prep.ps1 -ShrinkGB 120
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\windows\prep.ps1 -DryRun
#>
[CmdletBinding()]
param(
    [ValidateRange(20, 4096)][int]$ShrinkGB = 120,
    [int]$UsbDiskNumber = -1,
    [string]$DownloadDir = (Join-Path $env:USERPROFILE 'Downloads\dualboot'),
    [string]$Mirror = 'https://geo.mirror.pkgbuild.com/iso/latest',
    [switch]$SkipShrink,
    [switch]$SkipDownload,
    [switch]$SkipUsb,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # Invoke-WebRequest is much faster without the progress bar
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

function Step($m) { Write-Host "`n==> $m" -ForegroundColor Cyan }
function Ok($m)   { Write-Host "  ok  $m" -ForegroundColor Green }
function Warn($m) { Write-Host "  !!  $m" -ForegroundColor Yellow }
function Confirm-Action($q) {
    if ($DryRun) { Write-Host "  [dry-run] would ask: $q"; return $false }
    return ((Read-Host "$q [y/N]") -match '^[yY]$')
}
function GB($bytes) { [math]::Round($bytes / 1GB, 1) }
function Get-Text($uri) {
    $c = (Invoke-WebRequest -UseBasicParsing -Uri $uri).Content
    if ($c -is [byte[]]) { $c = [Text.Encoding]::UTF8.GetString($c) }
    return $c
}

New-Item -ItemType Directory -Force -Path $DownloadDir | Out-Null
Start-Transcript -Path (Join-Path $DownloadDir 'prep-log.txt') -Append | Out-Null
if ($DryRun) { Warn 'DRY RUN: nothing will be changed.' }

# ------------------------------------------------------------------ 1. checks
Step 'Checking firmware and disk'
if ($env:firmware_type -ne 'UEFI') {
    throw "Windows is booted in '$($env:firmware_type)' mode. This setup needs UEFI (Windows must be installed in UEFI/GPT mode)."
}
Ok 'Windows is booted in UEFI mode'

$secureBoot = $null
try { $secureBoot = Confirm-SecureBootUEFI } catch { }
if ($secureBoot) { Warn 'Secure Boot is ON. Turn it OFF in the BIOS before booting the Arch USB.' }
else { Ok 'Secure Boot is off' }

$cPart = Get-Partition -DriveLetter C
$sysDisk = Get-Disk -Number $cPart.DiskNumber
if ($sysDisk.PartitionStyle -ne 'GPT') { throw "Disk $($sysDisk.Number) is $($sysDisk.PartitionStyle), not GPT." }
if ($sysDisk.BusType -eq 'RAID') {
    Warn 'The Windows disk is behind RAID / Intel RST / VMD. Linux will not see it until the BIOS is set to AHCI.'
    Warn 'Safe way to switch: run  bcdedit /set {current} safeboot minimal  -> reboot to BIOS -> set AHCI ->'
    Warn 'boot Windows (Safe Mode) -> run  bcdedit /deletevalue {current} safeboot  -> reboot.'
}
Ok "Windows disk: #$($sysDisk.Number) $($sysDisk.FriendlyName), $(GB $sysDisk.Size) GB, GPT"

try {
    $bl = Get-BitLockerVolume -MountPoint 'C:'
    if ($bl.ProtectionStatus -eq 'On') {
        Warn 'BitLocker is ON for C:. Make sure your recovery key is saved: https://aka.ms/myrecoverykey'
        $kp = $bl.KeyProtector | Where-Object { $_.KeyProtectorType -eq 'RecoveryPassword' } | Select-Object -First 1
        if ($kp) { Write-Host "      Recovery key ID: $($kp.KeyProtectorId)" }
        if (Confirm-Action 'Suspend BitLocker for the next 3 reboots (so boot changes do not ask for the recovery key)?') {
            Suspend-BitLocker -MountPoint 'C:' -RebootCount 3 | Out-Null
            Ok 'BitLocker suspended for 3 reboots (it turns back on by itself)'
        }
    } else { Ok 'BitLocker is not protecting C:' }
} catch { Warn "Could not read BitLocker status ($($_.Exception.Message)). If C: is encrypted, save the recovery key first." }

# ------------------------------------------------------------------ 2. power + clock
Step 'Fast Startup, hibernation and clock'
$powerKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power'
$hiberboot = (Get-ItemProperty -Path $powerKey -Name HiberbootEnabled -ErrorAction SilentlyContinue).HiberbootEnabled
if ($hiberboot -ne 0) {
    if (Confirm-Action 'Turn off Fast Startup and hibernation? (needed so Linux can safely use the Windows drive)') {
        powercfg.exe /h off
        New-ItemProperty -Path $powerKey -Name HiberbootEnabled -Value 0 -PropertyType DWord -Force | Out-Null
        Ok 'Fast Startup and hibernation are off'
    }
} else { Ok 'Fast Startup is already off' }

$tzKey = 'HKLM:\SYSTEM\CurrentControlSet\Control\TimeZoneInformation'
$utc = (Get-ItemProperty -Path $tzKey -Name RealTimeIsUniversal -ErrorAction SilentlyContinue).RealTimeIsUniversal
if ($utc -ne 1) {
    if (Confirm-Action 'Make Windows keep the hardware clock in UTC (stops the clock jumping after using Linux)?') {
        New-ItemProperty -Path $tzKey -Name RealTimeIsUniversal -Value 1 -PropertyType DWord -Force | Out-Null
        Ok 'Hardware clock is UTC'
    }
} else { Ok 'Hardware clock is already UTC' }

# ------------------------------------------------------------------ 3. shrink C:
if (-not $SkipShrink) {
    Step "Free space for Linux ($ShrinkGB GB)"
    $want = [int64]$ShrinkGB * 1GB
    $sysDisk = Get-Disk -Number $cPart.DiskNumber
    if ($sysDisk.LargestFreeExtent -ge $want) {
        Ok "There is already $(GB $sysDisk.LargestFreeExtent) GB unallocated on disk $($sysDisk.Number); no shrink needed"
    } else {
        Write-Host '      Checking how far C: can shrink (can take a minute)...'
        $supported = Get-PartitionSupportedSize -DriveLetter C
        $newSize = $cPart.Size - $want
        $margin = 20GB
        if ($newSize -lt ($supported.SizeMin + $margin)) {
            throw ("C: can only shrink to about $(GB ($supported.SizeMin + $margin)) GB (incl. 20 GB margin) but would need to go to $(GB $newSize) GB. " +
                   'Free up space / run Disk Cleanup, or use a smaller -ShrinkGB.')
        }
        Write-Host "      C: $(GB $cPart.Size) GB  ->  $(GB $newSize) GB, leaving $ShrinkGB GB unallocated"
        if (Confirm-Action "Shrink C: by $ShrinkGB GB now?") {
            Resize-Partition -DriveLetter C -Size $newSize
            Ok "C: shrunk. $ShrinkGB GB is now unallocated (do NOT format it; the Linux installer uses it)"
        }
    }
}

# ------------------------------------------------------------------ 4. Arch ISO
$isoPath = $null
if (-not $SkipDownload) {
    Step 'Arch Linux ISO'
    $sums = Get-Text "$Mirror/sha256sums.txt"
    $m = [regex]::Match($sums, '(?m)^([0-9a-fA-F]{64})\s+\*?(archlinux-\d{4}\.\d{2}\.\d{2}-x86_64\.iso)\s*$')
    if (-not $m.Success) { throw "Could not find the ISO name in $Mirror/sha256sums.txt" }
    $isoHash = $m.Groups[1].Value
    $isoName = $m.Groups[2].Value
    $target = Join-Path $DownloadDir $isoName

    if ((Test-Path $target) -and ((Get-FileHash $target -Algorithm SHA256).Hash -eq $isoHash)) {
        Ok "$isoName already downloaded and verified"
        $isoPath = $target
    } elseif ($DryRun) {
        Write-Host "  [dry-run] would download $Mirror/$isoName (about 1.4 GB) and check SHA256"
    } else {
        Write-Host "      Downloading $isoName (about 1.4 GB)..."
        try { Start-BitsTransfer -Source "$Mirror/$isoName" -Destination $target -DisplayName 'Arch Linux ISO' }
        catch {
            Warn "BITS download failed ($($_.Exception.Message)); trying Invoke-WebRequest"
            Invoke-WebRequest -UseBasicParsing -Uri "$Mirror/$isoName" -OutFile $target
        }
        $got = (Get-FileHash $target -Algorithm SHA256).Hash
        if ($got -ne $isoHash) {
            Remove-Item $target -Force
            throw "SHA256 mismatch for $isoName (got $got, expected $isoHash). The file was deleted; run again."
        }
        Ok "$isoName downloaded and SHA256 verified"
        $isoPath = $target
    }
}
if (-not $isoPath) {
    $existing = Get-ChildItem -Path $DownloadDir -Filter 'archlinux-*-x86_64.iso' -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending | Select-Object -First 1
    if ($existing) { $isoPath = $existing.FullName }
}

# ------------------------------------------------------------------ 5. Ventoy USB
function Get-Ventoy {
    $rel = Invoke-RestMethod -Uri 'https://api.github.com/repos/ventoy/Ventoy/releases/latest' -Headers @{ 'User-Agent' = 'dualboot-prep' }
    $asset = $rel.assets | Where-Object { $_.name -match '^ventoy-[\d.]+-windows\.zip$' } | Select-Object -First 1
    if (-not $asset) { throw 'Could not find the Ventoy Windows zip in the latest Ventoy release.' }
    $zip = Join-Path $DownloadDir $asset.name
    if (-not (Test-Path $zip)) {
        Write-Host "      Downloading $($asset.name)..."
        Invoke-WebRequest -UseBasicParsing -Uri $asset.browser_download_url -OutFile $zip
    }

    $expected = $null
    if ($asset.PSObject.Properties['digest'] -and ("$($asset.digest)" -match '^sha256:([0-9a-fA-F]{64})$')) {
        $expected = $Matches[1]
    } else {
        $shaAsset = $rel.assets | Where-Object { $_.name -eq 'sha256.txt' } | Select-Object -First 1
        if ($shaAsset) {
            $txt = Get-Text $shaAsset.browser_download_url
            $mm = [regex]::Match($txt, "(?m)^([0-9a-fA-F]{64})\s+\*?$([regex]::Escape($asset.name))\s*$")
            if ($mm.Success) { $expected = $mm.Groups[1].Value }
        }
    }
    if ($expected) {
        $got = (Get-FileHash $zip -Algorithm SHA256).Hash
        if ($got -ne $expected) { Remove-Item $zip -Force; throw "SHA256 mismatch for $($asset.name); deleted it. Run again." }
        Ok "$($asset.name) SHA256 verified"
    } else {
        Warn "Ventoy did not publish a checksum for $($asset.name)."
        if (-not (Confirm-Action 'Use it without checking?')) { throw 'Stopped at Ventoy download.' }
    }

    $dir = Join-Path $DownloadDir ($asset.name -replace '\.zip$', '')
    if (-not (Test-Path $dir)) { Expand-Archive -Path $zip -DestinationPath $dir -Force }
    $exe = Get-ChildItem -Path $dir -Recurse -Filter 'Ventoy2Disk.exe' |
        Sort-Object { $_.FullName.Length } | Select-Object -First 1
    if (-not $exe) { throw "Ventoy2Disk.exe not found in $dir" }
    return $exe.FullName
}

if (-not $SkipUsb) {
    Step 'Bootable USB (Ventoy)'
    $usb = @(Get-Disk | Where-Object { $_.BusType -eq 'USB' -and -not $_.IsBoot -and -not $_.IsSystem })
    if (-not $isoPath -and -not $DryRun) {
        Warn "No Arch ISO in $DownloadDir yet, so skipping the USB. Run again without -SkipDownload."
    } elseif ($usb.Count -eq 0) {
        Warn 'No USB drive found. Plug one in and run again with -SkipShrink, or write the ISO with Rufus (GPT, UEFI non-CSM, DD mode).'
    } else {
        $usb | Format-Table Number, FriendlyName, @{ n = 'Size (GB)'; e = { GB $_.Size } } -AutoSize | Out-Host
        $n = $UsbDiskNumber
        if ($n -lt 0) {
            $ans = Read-Host 'Number of the USB disk to ERASE (Enter = skip)'
            if ([string]::IsNullOrWhiteSpace($ans)) { $n = -1 }
            elseif ($ans -notmatch '^\d+$') { throw "Not a number: $ans" }
            else { $n = [int]$ans }
        }
        $disk = $usb | Where-Object { $_.Number -eq $n }
        if ($n -lt 0) {
            Warn 'Skipped the USB.'
        } elseif (-not $disk) {
            throw "Disk $n is not one of the USB disks listed above."
        } elseif ($DryRun) {
            Write-Host "  [dry-run] would erase disk $n ($($disk.FriendlyName)), install Ventoy and copy the ISO"
        } else {
            $typed = Read-Host "ALL data on disk $n ($($disk.FriendlyName), $(GB $disk.Size) GB) will be erased. Type ERASE to continue"
            if ($typed -cne 'ERASE') {
                Warn 'Skipped the USB.'
            } else {
                $exe = Get-Ventoy
                $exeDir = Split-Path $exe
                Remove-Item (Join-Path $exeDir 'cli_done.txt'), (Join-Path $exeDir 'cli_log.txt') -ErrorAction SilentlyContinue
                Write-Host '      Installing Ventoy on the USB (about a minute)...'
                Start-Process -FilePath $exe -ArgumentList 'VTOYCLI', '/I', "/PhyDrive:$n", '/GPT' -WorkingDirectory $exeDir -Wait
                $done = Get-Content (Join-Path $exeDir 'cli_done.txt') -ErrorAction SilentlyContinue
                if ("$done".Trim() -ne '0') { throw "Ventoy install failed. See $exeDir\cli_log.txt" }

                $vol = $null
                for ($i = 0; $i -lt 30 -and -not $vol; $i++) {
                    Start-Sleep -Seconds 1
                    $vol = Get-Partition -DiskNumber $n -ErrorAction SilentlyContinue | Get-Volume -ErrorAction SilentlyContinue |
                        Where-Object { $_.FileSystemLabel -eq 'Ventoy' -and $_.DriveLetter } | Select-Object -First 1
                }
                if (-not $vol) { throw 'The Ventoy partition did not get a drive letter. Open it in Explorer and copy the ISO onto it yourself.' }
                Write-Host "      Copying the ISO to $($vol.DriveLetter):\ ..."
                Copy-Item -Path $isoPath -Destination "$($vol.DriveLetter):\"
                Ok "USB ready: Ventoy + $(Split-Path $isoPath -Leaf)"
            }
        }
    }
}

# ------------------------------------------------------------------ 6. next steps
Step 'Next steps'
Write-Host @'
  In the BIOS / UEFI settings:
    - Boot mode: UEFI only (CSM / Legacy OFF)
    - Secure Boot: OFF
    - Storage / SATA mode: AHCI (not RAID / RST / VMD - see the warning above if shown)
    - Fast Boot: OFF
    - Save (usually F10), then open the boot menu (F8 / F11 / F12 / Esc) and pick the USB

  In the Ventoy menu pick the Arch ISO, then on the Arch live USB:
    iwctl                                   (Wi-Fi only: station wlan0 connect "NAME", then exit)
    export GEMINI_API_KEY=...               (optional AI helper)
    curl -fsSLO https://raw.githubusercontent.com/kizo-88/Dualboot/main/linux/bootstrap.sh
    bash bootstrap.sh --dry-run             (shows the plan, changes nothing)
    bash bootstrap.sh                       (installs; asks you to type yes first)
'@
Stop-Transcript | Out-Null
if (Confirm-Action 'Reboot into the BIOS / UEFI settings now?') { shutdown.exe /r /fw /t 5 }
