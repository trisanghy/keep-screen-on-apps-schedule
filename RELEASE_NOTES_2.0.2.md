# Keep Screen On – Apps Schedule v2.0.2 Stable

## Changes / Thay đổi
- macOS: schedule and shutdown dates follow the selected Vietnamese, English or Chinese interface language, including new scheduler history and search.
- Native scheduler integration fixtures preserve explicit language selection on both platforms. Actual scheduled open/close remains mandatory.
- DMG packaging retries transient DiskImages resource contention and verifies the final image.
- Retains the v2.0.1 power card, separate shutdown schedule, native Windows x64/ARM64 and macOS Universal installers.
- Existing schedules and settings are preserved. Windows legacy v2.0.0-legacy.1 remains separate.

## Install / Cài đặt
Use the matching Setup/Portable/ZIP or macOS Universal DMG/ZIP. Verify SHA256SUMS.txt. macOS 13+; Windows 10/11 x64 or ARM64.

macOS Terminal (quit the old app first):

```bash
/bin/bash -c 'set -e; p=$(mktemp); trap "rm -f \"$p\"" EXIT; curl -fsSL https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_MAC_STABLE.sh -o "$p"; /bin/bash "$p"'
```

The script selects the latest official Stable and checks the release hash, bundle identifier, version and signature. macOS privacy permissions must be approved manually.

## Verification and limitations
Release publication is gated on native CI builds, integration, feature and visual tests, with actual CI PNGs and JSON reports. Shutdown/sleep/restart commands are intercepted in automated tests; physical hardware power behavior, permissions, Intel runtime and ARM64 Windows runtime require separate real-device validation. macOS is ad-hoc signed and not notarized; Windows binaries are not Authenticode signed. Do not disable OS protections.
