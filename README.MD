# 📱 Moto G Play (2024) Debloater — PowerShell ADB Script

A conservative, reversible debloat script for the Moto G Play (2024) Android smartphone, using ADB (Android Debug Bridge) via PowerShell.  
Designed to remove bloatware and telemetry while preserving OTA updates, texting, Bluetooth, Android Auto, and essential functions.

> ⚠️ This script disables apps instead of uninstalling them. Everything is easily reversible.

---

## ✨ Features

- ✅ **Safe**: Disables only non-essential and optional apps
- 🔄 **Reversible**: One-click restore of all previously disabled apps
- 📋 **Logging**: Outputs a timestamped `.csv` log of actions taken
- 🧪 **Verification**: Check the enabled/disabled status of all packages
- 🚀 **Batch or Manual**: Run all at once or confirm each package individually
- 🔍 **WhatIf Mode**: Preview actions without making changes

---

## 📦 Requirements

- Windows with **PowerShell 5.1+**
- [Android Platform Tools (ADB)](https://developer.android.com/tools/releases/platform-tools) installed and added to `PATH`
- USB debugging **enabled** on your Moto G Play (2024)
- USB cable connection with proper drivers installed

---

## 🛠️ Usage

Run this script from PowerShell **as Administrator** (if needed):

```powershell
# Run full safe+optional debloat and verification
.\disable-moto-g-play-debloat.ps1 -doall

# Disable safe set only
.\disable-moto-g-play-debloat.ps1 -disable

# Disable safe + optional
.\disable-moto-g-play-debloat.ps1 -disable -include_optional

# Re-enable all previously disabled packages
.\disable-moto-g-play-debloat.ps1 -enable

# Verify status (enabled/disabled/missing) of target packages
.\disable-moto-g-play-debloat.ps1 -verify
