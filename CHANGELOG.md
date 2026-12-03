# Changelog

## 2.0.2 (Stable)

- macOS: the scheduler, shutdown date and time, history, and search now display in Vietnamese, English or Chinese.
- Native integration tests now keep the selected language unchanged while checking that apps open and close as scheduled.
- DMG packaging now retries temporary DiskImages conflicts and verifies the finished disk image.
- This release keeps the native Windows x64/ARM64 and macOS Universal packages, along with the power settings card introduced in v2.0.1. The Legacy edition remains separate.
- [Published release](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v2.0.2) · [CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46895024855). Physical power and ARM64 Windows runtime remain separate validation items.

## 2.0.1

- macOS: reorganized the power settings card into Battery/AC columns, Display off/Sleep rows and separate shutdown schedule; explicit unscheduled state, aligned localized values and compact/wide layout regression captures. No change to power behavior.
- Stable release gate includes native visual JSON reports and five new power-card screenshots.

## 2.0.0-legacy.1 (Windows compatibility preview)

- Separate Go 1.20.14 x86 and x64 build targeting Windows 7 SP1/8/8.1 and 32-bit Windows 10; main Stable unchanged.
- DPI fallbacks, guarded DWM and native PowerShell selection on WOW64 fix cross-bitness scheduled closing.
- CI passed 98 visual/feature checks on each architecture, all four real scheduler bitness combinations, installer and EXE hash verification. Old-OS runtime still needs VM/device validation.
- Added public download links, actual release screenshots and test reports in the three README languages.

## 2.0.0 (Stable)

- Native Go/Win32 and SwiftUI/AppKit, responsive dashboard, power settings, task scheduling with warning 60 seconds before deadline, bulk management, backup/restore, debug, localization and menu-bar countdown.
- Stable release is gated on native builds, integration and visual feature checks on Windows x64 and macOS. ARM64 Windows and Intel Mac binaries are built; physical power actions, login and menu-bar compositor remain device-validation items.

## 2.0.0-beta.25

- macOS: responsive Windows-style wide dashboard at 1180×710 content points. Vertical navigation; 59/41 screen timer and controls columns; task form/upcoming schedules beside status/history; two-column settings. Compact layout retained. Native title bar no longer overlaps header, native fullscreen supported. Added actual wide-window screenshots and breakpoint/titlebar checks. Menu bar behavior and scheduler logic unchanged.

## 2.0.0-beta.24

- macOS: fit menu bar status width to visible content in idle, unlimited and timed modes. Resize at the peak of blur; keep in-window tab transition unchanged. Update status geometry tests.

## 2.0.0-beta.23

- macOS: restore the original Beta 18 in-window tab transition (360 ms ease-in-out opacity, respecting Reduce Motion). Remove tab-specific blur state and delayed tab switching. Keep the fixed-width menu-bar icon and its independent blur-only effect from Beta 22 unchanged.

## 2.0.0-beta.22

- macOS menu bar: fixed 84-point native status item and 76×20-point image canvas, with the original monitor glyph anchored in exactly the same position in both states. Reserve countdown space while idle to eliminate native menu-bar relocation. Two-phase 320 ms Gaussian blur without resizing, translation, or crossfade. Reuse Core Image input across animation frames. Added frame-by-frame invariant checks on item and image size during expansion and collapse. Real menu-bar compositor behavior still requires device validation.

## 2.0.0-beta.21

- macOS menu bar: restore the original native display symbol, preserve its aspect ratio in the countdown pill, and replace per-frame status-item resizing with a single native layout change between two subtle blur phases. Install the smaller image before shrinking; allow AppKit layout to settle before drawing the expanded image. Regression checks for exactly one length change per toggle and restored native glyph size.

## 2.0.0-beta.20

- macOS: two-phase Gaussian blur menu-bar expansion/collapse (320ms), smooth status width interpolation, no opacity crossfade. Keep-awake starts/stops immediately; countdown refresh does not restart animation. Tab transition now blurs out then in. Respect Reduce Motion. Regression tests cover transition settling and rapid clicks.

## 2.0.0-beta.19

- macOS: left click on menu bar now toggles the actual keep-awake assertion, starts the selected duration or unlimited mode, releases assertion on next click, and automatically returns to compact icon on expiration. Remembers the last valid duration and unlimited preference. Right-click menu unchanged. Tab transitions use a short blur-only effect without crossfade, respecting Reduce Motion. Added regression tests for timer, unlimited, stop, restart and expiration.

## 2.0.0-beta.18

- macOS: schedule search/sort/multi-select, inline run/edit/delete, expanded scrollable history, copy debug, quick status card, backup and restore, accent options, window sizing, opt-in notifications, native application discovery, 360ms transitions and macOS power timeout editor with administrator confirmation. Menu bar behavior retained.

## 2.0.0-beta.17

- macOS: left click toggles bordered menu-bar status with live countdown or infinity, right click alone opens quick menu; restores compact icon on second click. Added menu-bar state regression tests.

## 2.0.0-beta.16

- Fix dashboard declaration compilation failure. Buffer individual control paint and avoid redundant whole-window redraws when selecting task actions or the current tab. Avoid needless history list resets.

## 2.0.0-beta.15

- Windows: editable AC/DC display and sleep timeouts using native power-plan API, presets and custom input, readback verification and rollback on partial failure. Fix unused variable in prior dashboard build.

## 2.0.0-beta.14

- Windows: debug clipboard report, native AC/DC display and sleep timeouts, next app shutdown deadline, compact schedule form and collapsible editor to enlarge history and upcoming lists, asynchronous command failure reporting.

## 2.0.0-beta.13

- Windows: bulk selection, inline edit/delete, sort, JSON backup/restore, configurable accent and scale, optional result notifications and result counters.
- Both platforms: warning starts 60 seconds before deadline; dispatch at original time, cancel skips occurrence, independent due tasks are not delayed. Updated real fixture timing checks.

## 2.0.0-beta.12

- Windows: DPI-aware task toolbar sizing, icon and label alignment, full-width schedule search with stable task IDs and Vietnamese accent folding, richer task rows with repeat and application icons, dashboard quick awake/stop and live pending count.


## 2.0.0-beta.11

- Windows: atomic tab visibility and geometry updates, buffered background painting, no redundant moves, and 360 ms eased content crossfade respecting system animation preferences.

## 2.0.0-beta.10

- Windows: responsive sidebar dashboard on wide windows, split schedule and history, larger scrollable lists, native custom scrollbars, GDI+ antialiasing for embedded SVG and rounded cards, integrated logo, nonblocking indeterminate app loading, and run-now with existing warning safeguards.

## 2.0.0-beta.9

- Windows: auto-select new schedules, preserve selection by stable task ID on refresh, visibly highlight selected row, enable edit/delete only for valid selection, and select neighboring task after deletion. Regression test uses list mouse messages and multiple schedules.

## 2.0.0-beta.8

- Windows: searchable installed/running EXE application picker, app images and manual browse fallback.
- Embedded SVG vector assets for native interface controls; remove MDL2 icon font dependency.

## 2.0.0-beta.7

- Windows: DPI-aware window, scaled controls/fonts, fit to monitor work area, centered initial window and minimalist custom caption glyphs.

## 2.0.0-beta.6

- Windows: integrated client-area title bar, native DWM rounded corners in restored windows, custom minimize/maximize/restore/close, draggable header and resize hit-testing. Close still hides to tray.

## 2.0.0-beta.5

- Windows: macOS-inspired native GDI layout, gradient timer/navigation, action buttons, grouped settings, rounded inputs and schedule editing/clear app selection.
- Preserve settings, schedule execution and tray behavior. Add edit/save/cancel tests.

## 2.0.0-beta.4

- macOS: native SwiftUI visual overhaul, custom purple navigation, gradient timer, rounded preset controls, schedule and settings cards, app icon/path, editable schedules and clear app selection.
- Keep the original scheduling and IOKit logic, local configuration and menu bar controls. Run integration and safe feature tests before publishing.

## 2.0.0-beta.3

- Windows schedule/settings: rounded selector buttons and system popup menu; rounded date field and list cards; empty states, section headings and login toggle.
- Preserve existing scheduler, local configuration, translations and native runtime.
- Run open/close integration and safe Windows feature tests before release.

## 2.0.0-beta.2

- Windows: custom GDI rounded controls, purple selected states, centered timer, progress card, dark/light palettes and native title-bar styling.
- Native scheduling integration test on new binary and bundle before release.
- v2.0.0-beta.1 scheduled open/close integration passed on Windows x64 and macOS.

## 2.0.0-beta.1 (native, pending CI)

- Replace Electron with Go/Win32 and SwiftUI/AppKit; preserve old tag.
- New gradient monitor-and-clock icon, native tray and menu bar.
- Native timers, local schedules, settings, cancellation and history. New settings directory; no automatic Electron migration.
- CI builds Windows amd64/arm64 Setup and Portable; macOS Universal DMG and ZIP. Runtime verification pending.

## Unreleased

- Adopt MIT open-source license and include it in future packages.
- Document safe macOS installation and damaged-app troubleshooting.

## 1.0.0-beta.1

- Renamed to Keep Screen On – Apps Schedule.
- Shared Electron UI, purple dark/light/system themes and Vietnamese, English, Simplified Chinese.
- Editable numeric duration, countdown, unlimited mode, tray/menu bar.
- Local one-time/daily/weekly app and power schedules, cancellation window and history.
- CI builds and captures app window screenshots; beta until runtime validation.
