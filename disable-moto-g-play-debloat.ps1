<#
  disable-moto-g-play-debloat.ps1
  Conservative, reversible debloat for Moto G Play (2024) via ADB.
  PowerShell 5.1+ compatible.

  USAGE:
    .\disable-moto-g-play-debloat.ps1 -doall
    .\disable-moto-g-play-debloat.ps1 -disable [-include_optional] [-log ".\debloat.csv"]
    .\disable-moto-g-play-debloat.ps1 -enable  [-include_optional] [-log ".\debloat.csv"]
    .\disable-moto-g-play-debloat.ps1 -verify  [-include_optional]

  FLAGS:
    -WhatIf        : Preview actions without executing
    -Verbose       : Show detailed output
    -confirmEach   : Confirm before disabling each package
#>

param (
  [switch] $doall,
  [switch] $disable,
  [switch] $enable,
  [switch] $verify,
  [switch] $include_optional,
  [switch] $WhatIf,
  [switch] $Verbose,
  [switch] $confirmEach,
  [string] $log = ""
)

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Definition

# ---------- Exit Codes ----------
$EXIT_NO_FLAGS   = 1
$EXIT_NO_ADB     = 2
$EXIT_NO_DEVICE  = 3

# ---------- Banner ----------
function Show-AsciiBanner {
  param (
    [System.ConsoleColor] $Color = 'Cyan'
  )
  $art = @'
 __ __  ___  ___  ___   ___    ___  _    ___  _ _   ___  ___  ___  __  
|  \  \| . ||_ _|| . | /  _>  | . \| |  | . || | | <_  >|   |<_  >/. | 
|     || | | | | | | | | <_/\ |  _/| |_ |   |\   /  / / | / | / //_  .|
|_|_|_|`___' |_| `___' `____/ |_|  |___||_|_| |_|  <___>`___'<___> |_| 
                                                                      
 ___  ___  ___  _    ___  ___  ___  ___  ___  ___                      
| . \| __>| . >| |  | . || . ||_ _|| __>| . \/ __>                     
| | || _> | . \| |_ | | ||   | | | | _> |   /\__ \                     
|___/|___>|___/|___|`___'|_|_| |_| |___>|_\_\<___/  
------------------------------------------------------------------------
'@
  Write-Host $art -ForegroundColor $Color
}

function Show-Spinner {
  param (
    [string]$Message = "Working",
    [int]$DurationSeconds = 3,
    [int]$DelayMilliseconds = 100
  )

  $spinnerChars = @('|', '/', '-', '\')
  $endTime = (Get-Date).AddSeconds($DurationSeconds)
  $i = 0

  while ((Get-Date) -lt $endTime) {
    $char = $spinnerChars[$i % $spinnerChars.Count]
    Write-Host -NoNewline "`r$Message $char"
    Start-Sleep -Milliseconds $DelayMilliseconds
    $i++
  }

  # Clean up line
  Write-Host "`r$Message done.     "
}

# ---------- Usage ----------
function Show-Usage {
  $self = $MyInvocation.MyCommand.Name
  Write-Host "Usage:" -ForegroundColor Cyan
  Write-Host "  .\${self} -doall"
  Write-Host "  .\${self} -disable [-include_optional] [-log '.\debloat.csv']"
  Write-Host "  .\${self} -enable  [-include_optional] [-log '.\debloat.csv']"
  Write-Host "  .\${self} -verify  [-include_optional]"
  Write-Host ""
}

# ---------- Startup ----------
cls
Show-AsciiBanner
Start-Sleep -Seconds 1.2

if ($doall) {
  $disable = $true
  $include_optional = $true
  $verify = $true
  if ([string]::IsNullOrWhiteSpace($log)) {
    $log = ".\debloat-Log_$(Get-Date -Format 'yyyyMMdd-HHmmss').csv"
  }
}

if (-not ($disable -xor $enable -or $verify)) {
  Show-Usage
  exit $EXIT_NO_FLAGS
}

if (-not (Get-Command adb -ErrorAction SilentlyContinue)) {
  Write-Error "adb not found in PATH. Install Android platform-tools."
  exit $EXIT_NO_ADB
}

# Check ADB version
$adbVersion = & adb version 2>&1
if ($adbVersion -notmatch "Android Debug Bridge version 1\.") {
  Write-Warning "ADB version might be unsupported or unknown:"
  Write-Host "$adbVersion"
}

Write-Host ""
Show-Spinner -Message "Checking device..." -DurationSeconds 2
$dev = (& adb devices) -join "`n"
if ($dev -notmatch "device`r?$") {
  Write-Host "`n====================================================" -ForegroundColor DarkRed
  Write-Host " ERROR: No device detected. Enable USB debugging," -ForegroundColor Red
  Write-Host "        connect via USB, and install drivers if needed." -ForegroundColor Red
  Write-Host "====================================================" -ForegroundColor DarkRed

  & adb devices
  exit $EXIT_NO_DEVICE
}

Write-Host "Device OK." -ForegroundColor Green

# ---------- Logging ----------
if ([string]::IsNullOrWhiteSpace($log)) {
  $log = ".\debloat-$(Get-Date -Format 'yyyyMMdd-HHmmss').csv"
}

$logPath = Join-Path -Path $ScriptDir -ChildPath $log
$logDir  = Split-Path -Parent $logPath
if (-not (Test-Path $logDir)) {
  New-Item -Path $logDir -ItemType Directory -Force | Out-Null
}

$logHeader = "timestamp,action,package,status,message"
if (-not (Test-Path $logPath) -or (Get-Item $logPath).Length -eq 0) {
  $logHeader | Out-File -FilePath $logPath -Encoding utf8
}

function Write-LogRow([string]$action, [string]$pkg, [string]$status, [string]$message) {
  $now = (Get-Date).ToString("s")
  $msg = $message -replace '"', '""'
  "$now,$action,$pkg,$status,""$msg""" | Out-File -FilePath $logPath -Encoding utf8 -Append
}

# ---------- package sets ----------
# SAFE set (non-core; won’t break texting, BT, Android Auto, OTA)
$safe = @(
  # Base safe
  "android.autoinstalls.config.motorola.layout"
  "com.android.egg"
  "com.android.providers.partnerbookmarks"
  "com.motorola.android.fmradio"
  "com.motorola.android.providers.chromehomepage"
  "com.motorola.bug2go"
  "com.motorola.motocare"
  "com.motorola.motocit"
  "com.qualcomm.atfwd"

  # Added safe
  "com.glance.lockscreenM"
  "com.motorola.lifetimedata"
  "com.motorola.dynamicvolume"
  "com.motorola.dynamicvolumeoverlay"
  "com.qualcomm.atfwd2"
)

# OPTIONAL set (disable only if you don’t use these features)
$optional = @(
  "com.android.calllogbackup"                          # Call log backup
  "com.google.android.apps.restore"                    # Restore service
  "com.google.android.apps.wellbeing"                  # Digital Wellbeing
  "com.google.android.calculator"                      # Calculator
  "com.google.android.deskclock"                       # Clock/Alarm
  "com.google.android.printservice.recommendation"     # Print recs
  "com.android.dreams.basic"                           # Screensaver
  "com.android.bips"                                   # Built-in print service
  "com.android.printspooler"                           # Print spooler
  "com.motorola.gesture"                               # Moto gestures
  "com.motorola.personalize"                           # Themes/personalization
  "com.motorola.faceunlock"                            # Face unlock
  "com.motorola.wifi.motowifimetrics"                  # Wi-Fi telemetry
  "com.google.mainline.telemetry"                      # Google telemetry
  "com.google.android.federatedcompute"                # Federated compute
  "com.google.android.ondevicepersonalization.services" # On-device personalization
  "com.thundercomm.ar.core"                            # AR support
)

$protected = @(
  "com.motorola.paks",
  "com.motorola.paks.notification"
)

$targets = @()
$targets += $safe
if ($include_optional) {
  $targets += $optional
}

# ---------- Helper Functions ----------
function Test-PackagePresent($pkg) {
  & adb shell "pm list packages $pkg" 2>$null -match "package:$pkg"
}

function Get-PackageState($pkg) {
  if (-not (Test-PackagePresent $pkg)) { return "Missing" }
  if (& adb shell "cmd package list packages -d $pkg" 2>$null -match "package:$pkg") { return "Disabled" }
  if (& adb shell "cmd package list packages -e $pkg" 2>$null -match "package:$pkg") { return "Enabled" }
  return "Unknown"
}

function Disable-Package($pkg) {
  if ($WhatIf) {
    Write-Host "[WhatIf] Would disable: $pkg" -ForegroundColor Yellow
    return
  }

  if ($confirmEach) {
    $ans = Read-Host "Disable $pkg? [y/N]"
    if ($ans -notmatch '^(y|yes)$') {
      Write-Host "Skipped." -ForegroundColor Yellow
      return
    }
  }

  if ($protected -contains $pkg) {
    Write-Host ("{0,-60} SKIPPED_PROTECTED" -f $pkg) -ForegroundColor Yellow
    Write-LogRow "disable" $pkg "SKIPPED_PROTECTED" "Known protected package"
    return
  }

  if (-not (Test-PackagePresent $pkg)) {
    Write-Host ("{0,-60} MISSING" -f $pkg) -ForegroundColor Yellow
    Write-LogRow "disable" $pkg "MISSING" "Package not installed"
    return
  }

  $out = & adb shell "pm disable-user --user 0 $pkg" 2>&1
  if ($LASTEXITCODE -eq 0 -and $out -match "new state: disabled-user") {
    Write-Host ("{0,-60} OK" -f $pkg) -ForegroundColor Green
    Write-LogRow "disable" $pkg "OK" $out
  } else {
    Write-Host ("{0,-60} FAILED" -f $pkg) -ForegroundColor Red
    Write-LogRow "disable" $pkg "FAILED" $out
  }
}

function Enable-Package($pkg) {
  if (-not (Test-PackagePresent $pkg)) {
    Write-Host ("{0,-60} MISSING" -f $pkg) -ForegroundColor Yellow
    Write-LogRow "enable" $pkg "MISSING" "Package not installed"
    return
  }

  $out = & adb shell "pm enable --user 0 $pkg" 2>&1
  if ($LASTEXITCODE -eq 0 -and $out -match "new state: enabled") {
    Write-Host ("{0,-60} OK" -f $pkg) -ForegroundColor Green
    Write-LogRow "enable" $pkg "OK" $out
  } else {
    Write-Host ("{0,-60} FAILED" -f $pkg) -ForegroundColor Red
    Write-LogRow "enable" $pkg "FAILED" $out
  }
}

function Verify-Targets($list, $label) {
  Write-Host "`nVerifying $label..." -ForegroundColor Cyan
  foreach ($pkg in $list) {
    $state = Get-PackageState $pkg
    $color = switch ($state) {
      "Enabled"  { "Green" }
      "Disabled" { "Yellow" }
      "Missing"  { "DarkGray" }
      default    { "Red" }
    }
    Write-Host ("{0,-60} {1}" -f $pkg, $state) -ForegroundColor $color
  }
}

function Show-CompletionBanner {
  $msg = "Finished!"
  $pad = 4
  $bar = "=" * ($msg.Length + $pad)

  Write-Host ""
  Write-Host $bar -ForegroundColor DarkGreen
  Write-Host ("  {0}" -f $msg) -ForegroundColor Green
  Write-Host $bar -ForegroundColor DarkGreen
  Write-Host ""
}

# ---------- Actions ----------
if ($disable) {
  Write-Host "`nAbout to DISABLE the following packages:" -ForegroundColor Cyan
  $targets | ForEach-Object { Write-Host "  $_" }
  $ans = Read-Host "`nType YES to proceed"
  if ($ans -ne "YES") {
    Write-Host "Aborted. Log at $logPath"
    if ($verify) { Verify-Targets $targets "requested set" }
    exit 0
  }

  foreach ($pkg in $targets) {
    Disable-Package $pkg
  }

  Write-Host "`nDisable complete. Log: $logPath"
  if ($verify) { Verify-Targets $targets "post-disable" }

  $ans = Read-Host "`nReboot device now? (Y/N)"
  if ($ans -match '^(y|yes)$') {
    & adb reboot
  }

  Show-CompletionBanner
  exit 0
}

if ($enable) {
  Write-Host "`nRe-enabling packages..." -ForegroundColor Cyan
  foreach ($pkg in $targets) {
    Enable-Package $pkg
  }
  Write-Host "`nEnable complete. Log: $logPath"
  if ($verify) { Verify-Targets $targets "post-enable" }

  Show-CompletionBanner
  exit 0
}

if ($verify) {
  Verify-Targets $targets "requested set"
  exit 0
}
