# Open-source notices and release review / Thông báo mã nguồn mở

Repository: trisanghy/keep-screen-on-apps-schedule; branch: `main`. Reviewed 2026-12-06.

**First-party licensing:** MIT present. Do not overwrite existing copyright notices or infer a license for unidentified material.

## Findings from current source documentation and manifests
README identifies Go/Win32 and SwiftUI/AppKit/IOKit native targets, no current Electron runtime. apps/windows/go.mod has module declaration and Go 1.23, no require entries. Go toolchain/runtime is BSD-3-Clause (https://go.dev/LICENSE); Apple and Microsoft SDK/system APIs retain their platform terms. Python/Pillow/Cairo mentioned in build tooling: distinguish build-only usage from redistributable content. Audit installer and legacy artifacts separately.

## Distribution obligations
Preserve exact upstream copyright, license and NOTICE files. Record versions, source URLs, resolved transitive dependencies and actual shipped binaries/assets; provide corresponding source and replacement/relinking rights where required by copyleft terms. Verify model, font, artwork and media rights separately. A build tool does not automatically become a shipped dependency. Existing published binaries are not certified by this document.

**Status: initial inventory; full artifact-level review and any missing license texts remain pending.**
