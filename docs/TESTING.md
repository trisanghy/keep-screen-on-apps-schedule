# Kiểm thử / Testing

## Native (v2.0.2 and later)

The current desktop applications use Go/Win32 on Windows and SwiftUI/AppKit on macOS, not Electron.

- Windows: run `go test` in `apps/windows`; the [native CI](../.github/workflows/release.yml) builds x64 and ARM64, and runs scheduler integration and native feature/visual checks on x64.
- macOS: use Xcode Command Line Tools and the build script `bash scripts/build-mac.sh`; CI builds the Universal package, runs scheduler integration, feature checks and captures actual SwiftUI windows.
- The CI workflow produces verified preview artifacts, including SHA256SUMS; it does not authorize or publish a Stable release. The repository owner must explicitly authorize each Stable release.

## Evidence

- [Published v2.0.2](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v2.0.2) · [release CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46895024855).
- [Independent verification of all eight v2.0.1 installers](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46966032809).
- See [power testing](POWER-TESTING.md) for safe end-to-end procedures. Automated tests intercept destructive OS power actions; window captures do not prove physical menu-bar or power behavior.

## Physical device checks still required

Test Intel/AMD Windows 11, Windows ARM64, Apple Silicon and Intel Mac as applicable. Confirm timeout, unlimited mode, tray restore, quit, login startup, persistence, recurrence after clock changes, cancellation, app open/close including unsaved files, and power transitions on a disposable test machine. Verify downloaded package checksums, record OS version, architecture, outcomes and actual screenshots. Never run destructive power tests in shared CI; do not disable OS security globally. macOS permissions must be approved by the user.

Historical Electron test reports describe earlier releases only.
