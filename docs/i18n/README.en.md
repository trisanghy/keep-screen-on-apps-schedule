# Keep Screen On – Apps Schedule

**🌐 Languages** · [Tiếng Việt](../../README.md) · [English](README.en.md) · [简体中文](README.zh.md)

A desktop utility for Windows 11 and macOS. [Downloads / pre-releases](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases) · [Builds](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions) · [Changelog](../../CHANGELOG.md).

## Usage
1. Open the Screen tab, choose 15–120 minutes or type 1–10080 minutes; choose Unlimited to prevent display sleep until stopped. Press Start, then Stop to release the assertion.
2. In Schedules, select an action (open/close app, shutdown, sleep, restart), choose an app if needed, select a local date/time and recurrence, then Add schedule. Remove unwanted tasks from Upcoming.
3. App closing and power actions provide a 60-second cancel window. Save documents beforehand; OS permissions and unsaved document prompts can prevent completion. History reports requests, not proof of completion.
4. Closing the window hides it; use the Windows tray/macOS menu bar icon to reopen or quit. Schedules require the process to remain running. Missed tasks more than 60 seconds late are skipped; no wake-from-sleep or powered-off scheduling.
5. Settings includes Vietnamese, English, Chinese, dark/light/system themes and launch at login (OS permitting).

Windows: use Setup or Portable EXE. macOS: open DMG and drag the app to Applications, or unzip portable ZIP. Unsigned beta: verify hashes; do not disable system security. Build with Node.js 22+, `npm install`, `npm test`, `npm start`, `npm run dist`. See [testing checklist](../TESTING.md).
