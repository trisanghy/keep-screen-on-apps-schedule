# Keep Screen On – Apps Schedule 2.0.0

First stable native generation. Windows 11 x64/ARM64 and macOS 13+ universal (Apple Silicon/Intel).

- Native keep-awake countdown, five scheduled action types, recurring tasks and pre-deadline warning.
- Responsive purple dashboard, compact and wide layouts, native menu-bar/tray controls.
- Schedule search, sort, bulk management, app picker, debug, history, result counters, JSON backup/restore.
- AC/battery display and sleep settings, languages, themes, accents and optional notifications.
- Portable and installer downloads with SHA-256 checksums.

Release workflow requires passing macOS and Windows x64 integration and visual checks. Native power requests are intercepted in CI; physical sleep/shutdown/restart, login and menu-bar interaction still require real-device validation. Windows ARM64/Intel Mac runtime is not certified by the x64/Apple Silicon runner. Binaries are not publisher-signed or notarized. Mac ad-hoc signature only. Existing native settings are retained; old Electron settings are separate.

[README](https://github.com/trisanghy/keep-screen-on-apps-schedule/blob/main/README.md) · [CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions)
