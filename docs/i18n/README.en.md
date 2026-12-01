# Keep Screen On – Apps Schedule

[Tiếng Việt](../../README.md) · [English](README.en.md) · [简体中文](README.zh.md)

Native Windows 11 (Go/Win32) and macOS 13+ (SwiftUI/AppKit) utility. No Electron runtime or account. [Downloads](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases) · [CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions) · [Changelog](../../CHANGELOG.md).

- Keep the display awake for 15/30/60/120 minutes, 1–10,080 custom minutes, or indefinitely.
- Schedule app launch/close, sleep, shutdown or restart once, daily or weekly. Close/power warnings begin 60 seconds before the scheduled deadline; cancel skips that occurrence.
- Search, sort, edit, run now and bulk-delete schedules; app picker, history, statistics, debug, JSON backup/restore.
- AC/battery display and sleep settings, themes, five accents, three languages, optional notifications and login launch.
- Responsive wide dashboard with vertical navigation and columns. macOS menu-bar left-click toggles the configured timer; right-click opens the menu.

Download Setup or Portable EXE for Windows amd64/arm64, or universal DMG/ZIP for Apple Silicon/Intel. Check SHA256SUMS.txt. Binaries are not publisher signed/notarized; macOS is ad-hoc signed. Do not disable OS security globally.

On Mac, run the temporary launcher:
```bash
bash -c 'set -o pipefail; curl -fsSL "https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/RUN_MAC_LATEST_TEMP.sh?t=$(date +%s)" | bash'
```
It can select a tested CI artifact before Release (authenticated gh or local Swift compiler may be needed). Quit with Cmd+Q to clean temporary files; closing the window hides it. Settings remain local. Schedules require the app and logged-in session to remain running.

Stable requires native build, integration and visual checks. Physical power actions, login, menu-bar compositor and ARM64 Windows/Intel Mac runtime require device validation. See the [Vietnamese README](../../README.md) for full instructions. [MIT](../../LICENSE).
