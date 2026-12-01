# Keep Screen On – Apps Schedule

[Tiếng Việt](../../README.md) · [English](README.en.md) · [简体中文](README.zh.md)

**Keep your screen awake, automate app schedules, and manage power settings.** Native Go/Win32 for Windows 10/11 and SwiftUI/AppKit for macOS 13+. No Electron runtime or account. [Latest Stable](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/latest) · [Changelog](../../CHANGELOG.md) · [MIT](../../LICENSE)

<a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/00-wide-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/00-wide-screen.png" alt="Stable 2.0.0 macOS wide dashboard" width="1000"></a>

## Download and install

| Platform | Installer | Portable |
|---|---|---|
| Windows x64 | [Setup](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-amd64-Setup.exe) | [EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-amd64-Portable.exe) |
| Windows ARM64 | [Setup](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-arm64-Setup.exe) | [EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-arm64-Portable.exe) |
| macOS 13+ Apple Silicon / Intel | [Universal DMG](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-mac-universal.dmg) | [Universal ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-mac-universal.zip) |

[Stable 2.0.0](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v2.0.0) · [SHA-256](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/SHA256SUMS.txt).

### One-command macOS installation

```bash
bash -c 'set -o pipefail; curl -fsSL "https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_MAC_STABLE.sh?t=$(date +%s)" | bash'
```

The installer selects the newest published **Stable** (never Beta/CI), checks the checksum, bundle version and code signature, installs to Applications, and opens the app. No Homebrew, GitHub CLI or compiler is required. New installations fall back to ~/Applications if /Applications is not writable. Quit the existing app before updating. The application remains installed; only temporary installation files are removed. Alternatively, drag the app from the DMG to Applications.

On Windows, use Setup for installation or the Portable EXE to run without installing. Native packages are not publisher-signed/notarized (macOS ad-hoc signature); verify checksums and do not disable system security globally.

## Legacy Windows preview

Windows 7 SP1, 8 and 8.1 require a separate Go 1.20.14 x64/x86 build. See [Legacy CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/workflows/windows-legacy.yml) and [Releases](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases). Runtime on old Windows is not yet verified; current CI tests the preview on a modern Windows runner. PowerShell 3+ is needed for app discovery (5.1 recommended). Unsupported operating systems and Go 1.20 no longer receive routine security fixes.

## Features

- Keep awake for 15/30/60/120 minutes, 1–10,080 custom minutes or indefinitely; countdown and progress.
- Schedule app launch/close, sleep, shutdown or restart once, daily or weekly. Close/power warnings start 60 seconds before the deadline; cancellation skips that occurrence. Run-now close/power requests also warn for 60 seconds.
- App picker, search, sort, edit, run now, bulk delete, history, status counts and debug export.
- View/edit AC and battery display/sleep timeout. Optional login launch and notifications, three languages, dark/light/system themes and five accent colors.
- Native tray/menu bar, responsive dashboard (wide at 1180×710 logical points), JSON backup/restore.

## Actual screenshots

Stable 2.0.0 CI captures, not mockups.

| Wide window | Windows 10/11 | macOS |
|---|---|---|
| **Screen** | <a href="../screenshots/v2.0.0/stable-2.0.0-windows-wide-screen.png"><img src="../screenshots/v2.0.0/stable-2.0.0-windows-wide-screen.png" alt="Windows Screen" width="480"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/00-wide-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/00-wide-screen.png" alt="macOS Screen" width="480"></a> |
| **Schedules** | <a href="../screenshots/v2.0.0/stable-2.0.0-windows-wide-schedule.png"><img src="../screenshots/v2.0.0/stable-2.0.0-windows-wide-schedule.png" alt="Windows Schedules" width="480"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/00-wide-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/00-wide-schedule.png" alt="macOS Schedules" width="480"></a> |
| **Settings** | <a href="../screenshots/v2.0.0/stable-2.0.0-windows-wide-settings.png"><img src="../screenshots/v2.0.0/stable-2.0.0-windows-wide-settings.png" alt="Windows Settings" width="480"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/00-wide-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/00-wide-settings.png" alt="macOS Settings" width="480"></a> |

<details>
<summary>Compact window · Windows / macOS</summary>

| | Screen | Schedules | Settings |
|---|---|---|---|
| Windows | <a href="../screenshots/v2.0.0/stable-2.0.0-windows-compact-screen.png"><img src="../screenshots/v2.0.0/stable-2.0.0-windows-compact-screen.png" alt="Windows Screen" width="300"></a> | <a href="../screenshots/v2.0.0/stable-2.0.0-windows-compact-schedule.png"><img src="../screenshots/v2.0.0/stable-2.0.0-windows-compact-schedule.png" alt="Windows Schedules" width="300"></a> | <a href="../screenshots/v2.0.0/stable-2.0.0-windows-compact-settings.png"><img src="../screenshots/v2.0.0/stable-2.0.0-windows-compact-settings.png" alt="Windows Settings" width="300"></a> |
| macOS | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/macos-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/macos-screen.png" alt="macOS Screen" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/macos-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/macos-schedule.png" alt="macOS Schedules" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/macos-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/macos-settings.png" alt="macOS Settings" width="300"></a> |

</details>

## Usage

Choose a preset or custom duration and Start. Stop releases the keep-awake assertion. On macOS, left-click the menu bar icon to toggle the configured duration; right-click opens the quick menu. Closing the window keeps the app running; Cmd+Q/Quit exits it.

For schedules, choose an action, application when needed, date/time and recurrence. Add, edit or manage schedules in the list. Closing sends a graceful request, not a forced kill. Power requests depend on permissions and OS behavior; save work first. The app and logged-in session must remain running; it does not wake a sleeping or powered-off machine.

Configure power timeouts separately for battery and AC (0 means never). macOS may require administrator approval. Export JSON for backup; restoring requires confirmation and backups the previous configuration. Native data is local: Windows `%APPDATA%\KeepScreenOnNative\settings.json`, Mac `~/Library/Application Support/KeepScreenOnNative/settings.json`. Older Electron settings are separate.

## Verification and development

[Stable CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46688594323) passed native builds, Windows x64/macOS real app scheduling integration and visual harness tests. [Windows report](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/windows.json) · [Mac report](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/macos.json). Physical power actions are intercepted in CI; real login, menu bar compositor and ARM64 Windows/Intel Mac runtime need device validation.

Build Windows with Go 1.23+ and NSIS; Mac with Swift/Xcode Command Line Tools, icon generation via Python Pillow/CairoSVG and `bash scripts/build-mac.sh`. [Workflow](../../.github/workflows/release.yml). For troubleshooting, verify downloads and include a redacted debug report in [Issues](https://github.com/trisanghy/keep-screen-on-apps-schedule/issues). More detail in the [Vietnamese README](../../README.md).
