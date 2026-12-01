# Keep Screen On 2.0.0 Legacy — compatibility preview 1

**Released · Windows x86 (32-bit) and x64 (64-bit) · Go 1.20.14**

Targets Windows 7 SP1, 8, 8.1 and 32-bit Windows 10. Separate compatibility build of Stable 2.0.0, not a replacement for the [main Stable release](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v2.0.0).

## Download

| Architecture | Installer | Portable | ZIP |
|---|---|---|---|
| **x86 / 32-bit** | [Setup EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-386-Setup.exe) · 1.25 MB | [Portable EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-386-Portable.exe) · 2.62 MB | [ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-386-Portable.zip) · 1.21 MB |
| **x64 / 64-bit** | [Setup EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-amd64-Setup.exe) · 1.27 MB | [Portable EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-amd64-Portable.exe) · 2.71 MB | [ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-amd64-Portable.zip) · 1.23 MB |

[SHA-256 checksums](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/SHA256SUMS.txt) · [README](https://github.com/trisanghy/keep-screen-on-apps-schedule#readme)

Check System type in Control Panel and choose the corresponding architecture. Setup installs the application; Portable runs without installation. Quit the existing app before switching builds. Native settings and schedules use the same format; back up JSON before switching.

## Changes

- Go 1.20.14 runtime for older Windows; fallback DPI APIs and guarded DWM decorations.
- x86 uses native GDI fallback. Original application icon and core Native features retained.
- Fixed the observed 32-bit → 64-bit scheduled close failure by selecting native system PowerShell via Sysnative on WOW64.
- PowerShell 3+ is needed for automatic app discovery (5.1 recommended); manual EXE selection is available.

## Verified test results

[Release CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46696222382) succeeded. Both architectures passed 98 GUI/feature checks (196 total), unit tests, native PowerShell bitness, installer installation and installed EXE hash comparison. Four real scheduler combinations passed:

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

The automated suite covers keep-awake, presets, custom/unlimited timer, scheduling, recurring tasks, warning/cancel, picker/search, edit/delete, backup, history, themes, languages, layout/DPI, tray callbacks and power routing.

## Actual application screenshots

| | Screen | Schedules | Settings |
|---|---|---|---|
| **x86** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-screen.png" alt="Legacy 386 Screen" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-schedule.png" alt="Legacy 386 Schedules" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-settings.png" alt="Legacy 386 Settings" width="320"></a> |
| **x64** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-screen.png" alt="Legacy amd64 Screen" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-schedule.png" alt="Legacy amd64 Schedules" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-settings.png" alt="Legacy amd64 Settings" width="320"></a> |

Captured from the released executables on the current Windows CI runner. Not screenshots from Windows 7/8/8.1.

## Compatibility limits

**Preview, not certified old-OS support.** Actual Windows 7/8/8.1 or 32-bit OS runtime still requires device/VM verification. Five groups were not tested directly: physical power operations (intercepted in CI), actual display idle timeout, login after reboot, native file chooser/tray popup clicks, and invalid-input modal visuals. Unsigned builds. Windows 7/8/8.1 and Go 1.20 no longer receive routine security updates. No XP/Vista support. Do not disable OS security globally.

[Go 1.20 platform reference](https://go.dev/doc/go1.20#ports) · [Report a problem](https://github.com/trisanghy/keep-screen-on-apps-schedule/issues)
