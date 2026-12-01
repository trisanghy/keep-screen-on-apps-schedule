# 0.2.5 macOS Preview
- Pin a clipboard item as an editable independent desktop note (toolbar or context menu); create blank notes from note manager or tray menu.
- Floating native panels, resize, move, six paper colors, toggle always-on-top, copy note text or image, hide/reopen, confirmed delete. File paths are stored as text; images up to 10 MiB per note, larger images fall back to summary.
- Notes stored separately in local notes.json, atomic writes, owner-only file permissions, restore visible notes on app start. No automatic cloud sync; notes are not included in history backup and not encrypted. Existing history and hotkeys retained.
- Pending CI and interactive verification. macOS only.

# 0.2.4 macOS Preview
- All 23 global shortcuts support both direct keyboard recording and manual key selection with independent Cmd/Ctrl/Option/Shift toggles, preview and Save/Cancel.
- Manual key list includes A–Z, 0–9, F1–F20, navigation, punctuation and keypad. Both paths use same validation and conflict handling. Ordinary typing keys require Cmd/Ctrl/Option; OS-reserved shortcuts may remain unavailable. Bare F keys allowed.
- Existing history, themes, click behaviors and launcher retained. CI and interactive verification pending.

# 0.2.3 macOS Preview
- Individually record or disable all 23 global shortcuts, including each recent/favorite slot; scrollable shortcut settings, persisted assignments, reset defaults and conflict checks.
- Allow bare F1–F20 and modified Escape; ordinary typing keys require Command, Control or Option to avoid intercepting normal input. Escape alone cancels recording. OS-reserved shortcuts may not be available.
- Existing clipboard data, themes and launcher retained. CI and interactive verification pending.

# 0.2.2 macOS Preview
- Remove sidebar and restore horizontal history, favorites and queue tabs; compact default window width; retain theme and version display.
- Relative timestamps in whole minutes/hours/days, no seconds or second-by-second animation.
- Single click copies to clipboard; double-click pastes directly (Accessibility permission required). Preserve context menus and multi-selection keyboard modifiers.
- Record custom global shortcuts for show/hide, plain-text toggle and queue-next; check conflicts, keep old shortcut if registration fails; restore defaults. Existing 20 numeric hotkeys remain optional.
- Pending CI compilation, launch and interactive verification. Windows unchanged in this round.

# 0.2.1 Preview
- Display version, CI build number and source commit in macOS window title, header and settings; Windows title includes version and build.
- Publish a tested Universal DMG and SHA256 to a dedicated artifact-only branch, experiment/open-clipboard-builds, before publishing a GitHub Release. No changes to main.
- Windows: disambiguate searchBox from std::search (previous CI compilation error).
- CI and actual UI verification pending.

# Open Clipboard Pro 0.2.0 Preview
- macOS: Vietnamese and English UI selector, persistent collapsible navigation, Open IPTV Pro navy/purple design tokens, System/Light/Dark/AMOLED plus six color palettes, configurable accent, sorting, source/date filtering, trim/uppercase/lowercase copy.
- Windows: Vietnamese/English and Light/Dark/AMOLED via notification-area context menu, persisted preferences. Native button chrome remains system-controlled on legacy Windows.
- Mac launch smoke now runs in temporary mode. Windows CI uses smaller targeted MinGW packages.
- Reference: Open IPTV Pro web/online commit f28a2ebdb0286893c063bf0c8515d18d8805b726, styles.css, theme-boot.js, web-three-theme-consistency-20261122.css.
- Pending: actual compilation, screenshot verification, complete localization including dynamic messages, legacy Windows runtime verification, full Pro parity. No Stable release.
