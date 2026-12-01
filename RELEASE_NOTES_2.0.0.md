# Keep Screen On – Apps Schedule 2.0.0 Stable

**Native desktop utility · Windows 10/11 x64 & ARM64 · macOS 13+ Universal**

The first stable native generation replaces the old Electron runtime with Go/Win32 and SwiftUI/AppKit. No account required; settings and schedules remain local.

## Downloads

| Platform | Installer | Portable |
|---|---|---|
| Windows x64 | [Setup EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-amd64-Setup.exe) · 1.38 MB | [Portable EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-amd64-Portable.exe) · 3.00 MB |
| Windows ARM64 | [Setup EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-arm64-Setup.exe) · 1.27 MB | [Portable EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-arm64-Portable.exe) · 2.89 MB |
| macOS Universal | [DMG](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-mac-universal.dmg) · 1.78 MB | [ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-mac-universal.zip) · 1.25 MB |

[SHA-256 checksums](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/SHA256SUMS.txt) · [Installation guide (including one-command macOS installation)](https://github.com/trisanghy/keep-screen-on-apps-schedule#readme)

For Windows 7 SP1/8/8.1 or 32-bit Windows 10, use the separate [Legacy compatibility preview](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v2.0.0-legacy.1). Stable remains the recommended channel for modern systems.

## Highlights

- Keep-awake countdown, presets, custom duration, unlimited mode, native power assertions.
- Schedule launch, graceful close, sleep, shutdown and restart; once/daily/weekly, cancellable warning 60 seconds before the deadline.
- App picker, schedule search/sort/edit/bulk actions, history, statistics, debug and JSON backup/restore.
- AC/battery display and sleep timeouts, 3 languages, 5 accents, themes and optional notifications/login launch.
- Responsive compact/wide dashboard and native Windows tray/macOS menu bar.

## Actual screenshots

| Windows x64 — released executable | macOS — native wide window |
|---|---|
| <img src="https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/docs/screenshots/v2.0.0/stable-2.0.0-windows-wide-screen.png" width="480" alt="Windows Stable"> | <img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/00-wide-screen.png" width="480" alt="macOS Stable"> |

[Full gallery](https://github.com/trisanghy/keep-screen-on-apps-schedule#ảnh-giao-diện-thực-tế). Windows screenshots in the README were recaptured from the published EXE with the correct application icon; binaries and release assets are unchanged.

## Verification & limitations

[Stable CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46688594323) passed native builds, x64 Windows/macOS integration and native visual checks. [Windows integration](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/windows.json) · [macOS integration](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/macos.json). Physical sleep/shutdown/restart, login and menu-bar compositor require device testing; ARM64 Windows and Intel Mac runtime are not certified by CI. Windows binaries are unsigned; Mac uses ad-hoc signing, not notarization. Verify checksums and do not disable OS security globally.

Existing Native settings are retained; historical Electron settings are separate. [README](https://github.com/trisanghy/keep-screen-on-apps-schedule#readme) · [Changelog](https://github.com/trisanghy/keep-screen-on-apps-schedule/blob/main/CHANGELOG.md) · [Issues](https://github.com/trisanghy/keep-screen-on-apps-schedule/issues).
