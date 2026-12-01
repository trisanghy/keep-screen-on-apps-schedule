# Windows Legacy compatibility preview 2.0.0-legacy.1

Separate build of native Stable 2.0.0 with Go 1.20.14, intended for Windows 7 SP1, Windows 8 and Windows 8.1. Also intended for 32-bit Windows 10. x86/386 and amd64 packages. No changes to the existing Stable tag, macOS package or user configuration format.

- Older DPI API fallback and guarded DWM decorations; x86 uses native GDI fallback rather than amd64-specific GDI+.
- Preserves keep-awake, scheduler, native controls and power settings.
- App discovery uses PowerShell 3 or newer (5.1 recommended); manual file selection remains available. Some functions depend on OS policy and permissions.
- CI requires unit tests, native PowerShell bitness checks, real scheduler integration against both x86 and x64 fixture applications for each build, native visual feature regression, and installer file/hash verification on a current Windows runner. The first x86 integration detected a real WOW64 close failure; native system PowerShell selection addresses it. These tests do NOT certify Windows 7/8/8.1 runtime compatibility; actual older OS or VM testing is required.
- Unsigned preview. Windows 7/8/8.1 and Go 1.20 are out of routine security support. Not recommended for security-critical systems. No XP or Vista support.

Download the architecture matching the computer and verify SHA256SUMS.txt. This preview is not the latest Stable release.

Go platform reference: https://go.dev/doc/go1.20#ports
