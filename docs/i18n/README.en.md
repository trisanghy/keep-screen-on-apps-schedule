# Keep Screen On – Apps Schedule

## 🌐 Languages / Ngôn ngữ

[**🇻🇳 Tiếng Việt**](https://github.com/trisanghy/keep-screen-on-apps-schedule/blob/main/README.md) · [**🇬🇧 English**](https://github.com/trisanghy/keep-screen-on-apps-schedule/blob/main/docs/i18n/README.en.md) · [**🇨🇳 简体中文**](https://github.com/trisanghy/keep-screen-on-apps-schedule/blob/main/docs/i18n/README.zh.md)

## Install or update with one command

Close the app before updating. The installer downloads and verifies the Stable release, installs the app, creates a desktop shortcut and opens it. You do not need any additional tools. Approve permissions on macOS when prompted. If you use 32-bit Windows, choose the separate Legacy release.

**macOS — Terminal**

```bash
/bin/bash -c 'set -e; p=$(mktemp); trap "rm -f \"$p\"" EXIT; curl -fsSL https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_MAC_STABLE.sh -o "$p"; /bin/bash "$p"'
```

**Windows — CMD / PowerShell**

```bat
powershell.exe -NoProfile -Command "& ([scriptblock]::Create((Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_WINDOWS_STABLE.ps1').Content))"
```

[Stable Releases](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/latest)


[Tiếng Việt](../../README.md) · [English](README.en.md) · [简体中文](README.zh.md)

**Keep your screen awake when you need it, and let your computer follow your schedule.** Whether you are giving a presentation or waiting for a long download, you can keep the display on, schedule apps and manage power settings. The app uses Go/Win32 on Windows 10/11 and SwiftUI/AppKit on macOS 13+. No Electron runtime or account is required. [Latest Stable](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/latest) · [Changelog](../../CHANGELOG.md) · [MIT](../../LICENSE)

<a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-screen.png" alt="Stable 2.0.2 macOS wide dashboard" width="1000"></a>

### macOS power card — Stable 2.0.2

Battery/AC settings, display/sleep controls and separate shutdown schedule. Captures from release CI; physical Mac validation is still required.

<a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-lang-1.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-lang-1.png" alt="macOS power card — Stable 2.0.2" width="1000"></a>

[Vietnamese](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-lang-0.png) · [English](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-lang-1.png) · [Chinese](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-lang-2.png) · [Light theme](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-light.png) · [Compact window](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-compact.png)

[macOS visual JSON](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-visual.json) · [Windows visual JSON](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/windows-visual.json)


## Download and install

| Platform | Installer | Portable |
|---|---|---|
| Windows x64 | [Setup](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-amd64-Setup.exe) | [EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-amd64-Portable.exe) · [ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-amd64-Portable.zip) |
| Windows ARM64 | [Setup](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-arm64-Setup.exe) | [EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-arm64-Portable.exe) · [ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-arm64-Portable.zip) |
| macOS 13+ Apple Silicon / Intel | [Universal DMG](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-mac-universal.dmg) | [Universal ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-mac-universal.zip) |

[Stable 2.0.2](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v2.0.2) · [SHA-256](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/SHA256SUMS.txt).

### One-command macOS installation

```bash
bash -c 'set -o pipefail; curl -fsSL "https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_MAC_STABLE.sh?t=$(date +%s)" | bash'
```

The installer selects the newest published **Stable** (never Beta/CI), checks the checksum, bundle version and code signature, installs to Applications, and opens the app. No Homebrew, GitHub CLI or compiler is required. New installations fall back to ~/Applications if /Applications is not writable. Quit the existing app before updating. The application remains installed; only temporary installation files are removed. Alternatively, drag the app from the DMG to Applications.

On Windows, use Setup for installation or the Portable EXE to run without installing. Native packages are not publisher-signed/notarized (macOS ad-hoc signature); verify checksums and do not disable system security globally.


**Testing status:** v2.0.2 is the published Stable. Subsequent main CI produces preview artifacts only, without automatic Stable publishing. Scheduler tests passed on macOS and Windows x64; ARM64 is build-verified only. [Native CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/workflows/release.yml) · [Feature tests](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/workflows/native-feature-tests.yml).

## Legacy Windows — compatibility preview

**v2.0.0-legacy.1 is available.** Separate Go 1.20.14 build targeting Windows 7 SP1, 8, 8.1 and 32-bit Windows 10. Includes DPI fallbacks and native PowerShell selection to fix WOW64 cross-bitness app discovery/closing. Prefer Stable for Windows 10/11 x64/ARM64; no XP/Vista support.

| Architecture | Installer | Portable | ZIP |
|---|---|---|---|
| **x86 / 32-bit** | [Setup EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-386-Setup.exe) · 1.25 MB | [Portable EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-386-Portable.exe) · 2.62 MB | [ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-386-Portable.zip) · 1.21 MB |
| **x64 / 64-bit** | [Setup EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-amd64-Setup.exe) · 1.27 MB | [Portable EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-amd64-Portable.exe) · 2.71 MB | [ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-amd64-Portable.zip) · 1.23 MB |

[Legacy release](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v2.0.0-legacy.1) · [SHA-256](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/SHA256SUMS.txt) · [CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46696222382)

Select the architecture matching System type in Control Panel. PowerShell 3+ is required for app discovery (5.1 recommended); manual EXE selection is available. The legacy OS and Go 1.20 no longer receive routine security updates. Both builds passed 98 GUI/feature checks and four real cross-bitness scheduler combinations on a current Windows runner. **Actual Windows 7/8/8.1 runtime remains unverified.**

## Features

- Keep awake for 15/30/60/120 minutes, 1–10,080 custom minutes or indefinitely; countdown and progress.
- Schedule app launch/close, sleep, shutdown or restart once, daily or weekly. Close/power warnings start 60 seconds before the deadline; cancellation skips that occurrence. Run-now close/power requests also warn for 60 seconds.
- App picker, search, sort, edit, run now, bulk delete, history, status counts and debug export.
- View/edit AC and battery display/sleep timeout. Optional login launch and notifications, three languages, dark/light/system themes and five accent colors.
- Native tray/menu bar, responsive dashboard (wide at 1180×710 logical points), JSON backup/restore.

## Actual screenshots

Stable 2.0.2 CI captures, not mockups.

| Wide window | Windows 10/11 | macOS |
|---|---|---|
| **Screen** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-screen.png" alt="Windows Screen" width="480"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-screen.png" alt="macOS Screen" width="480"></a> |
| **Schedules** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-schedule.png" alt="Windows Schedules" width="480"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-schedule.png" alt="macOS Schedules" width="480"></a> |
| **Settings** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-settings.png" alt="Windows Settings" width="480"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-settings.png" alt="macOS Settings" width="480"></a> |

<details>
<summary>Compact window · Windows / macOS</summary>

| | Screen | Schedules | Settings |
|---|---|---|---|
| Windows | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-screen.png" alt="Windows Screen" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-schedule.png" alt="Windows Schedules" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-settings.png" alt="Windows Settings" width="300"></a> |
| macOS | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-screen.png" alt="macOS Screen" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-schedule.png" alt="macOS Schedules" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-settings.png" alt="macOS Settings" width="300"></a> |

</details>


### Windows Stable feature verification screenshots

| App picker | Power settings | Light theme |
|---|---|---|
| <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/12-picker-installed.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/12-picker-installed.png" alt="App picker" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-power-editor.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-power-editor.png" alt="Power settings" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/29-light-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/29-light-screen.png" alt="Light theme" width="320"></a> |

Native feature harness windows using the verified published Stable executable icon.

### Legacy screenshots

| | Screen | Schedules | Settings |
|---|---|---|---|
| **x86** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-screen.png" alt="Legacy 386 Screen" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-schedule.png" alt="Legacy 386 Schedules" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-settings.png" alt="Legacy 386 Settings" width="320"></a> |
| **x64** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-screen.png" alt="Legacy amd64 Screen" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-schedule.png" alt="Legacy amd64 Schedules" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-settings.png" alt="Legacy amd64 Settings" width="320"></a> |

Captured from the released EXEs on current Windows CI, not Windows 7/8 devices.

## Usage

Choose a preset or custom duration and Start. Stop releases the keep-awake assertion. On macOS, left-click the menu bar icon to toggle the configured duration; right-click opens the quick menu. Closing the window keeps the app running; Cmd+Q/Quit exits it.

For schedules, choose an action, application when needed, date/time and recurrence. Add, edit or manage schedules in the list. Closing sends a graceful request, not a forced kill. Power requests depend on permissions and OS behavior; save work first. The app and logged-in session must remain running; it does not wake a sleeping or powered-off machine.

Configure power timeouts separately for battery and AC (0 means never). macOS may require administrator approval. Export JSON for backup; restoring requires confirmation and backups the previous configuration. Native data is local: Windows `%APPDATA%\KeepScreenOnNative\settings.json`, Mac `~/Library/Application Support/KeepScreenOnNative/settings.json`. Older Electron settings are separate.

## Verification and development

[Stable CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46895024855) passed native builds, Windows x64/macOS real app scheduling integration and visual harness tests. [Windows report](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/windows.json) · [Mac report](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos.json). Physical power actions are intercepted in CI; real login, menu bar compositor and ARM64 Windows/Intel Mac runtime need device validation.

### Legacy verification

[Legacy CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46696222382) passed Go 1.20.14 builds, native PowerShell bitness, actual installer/EXE hash verification and 196 GUI/feature checks (98 per architecture).

| Keep Screen On | Target app | CI evidence |
|---|---|---|
| x86 | x86 | [PASS](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-target-386-integration.json) |
| x86 | x64 | [PASS](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-target-amd64-integration.json) |
| x64 | x86 | [PASS](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-target-386-integration.json) |
| x64 | x64 | [PASS](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-target-amd64-integration.json) |

| Legacy verification | Report |
|---|---|
| x86 · 98/98 passed | [JSON](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-visual.json) |
| x64 · 98/98 passed | [JSON](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-visual.json) |

Physical power operations, physical display timeout, login after reboot, native file chooser/tray popup interaction and invalid-input modal visuals were not tested directly. Actual Windows 7/8/8.1 runtime is unverified.

Build Stable Windows with Go 1.23+ and NSIS; Legacy uses Go 1.20.14 and an isolated compatibility source copy (`docs/legacy/prepare.py`); Mac with Swift/Xcode Command Line Tools, icon generation via Python Pillow/CairoSVG and `bash scripts/build-mac.sh`. [Workflow](../../.github/workflows/release.yml). For troubleshooting, verify downloads and include a redacted debug report in [Issues](https://github.com/trisanghy/keep-screen-on-apps-schedule/issues). More detail in the [Vietnamese README](../../README.md).
