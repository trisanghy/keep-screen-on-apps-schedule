# Keep Screen On – Apps Schedule

[Tiếng Việt](../../README.md) · [English](README.en.md) · [简体中文](README.zh.md)

适用于 Windows 11（Go/Win32）和 macOS 13+（SwiftUI/AppKit）的原生工具，无需 Electron 或账号。[下载](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases) · [构建](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions) · [更新日志](../../CHANGELOG.md)。

- 保持亮屏 15/30/60/120 分钟、自定义 1–10080 分钟或无限制。
- 定时打开/关闭应用、睡眠、关机或重启；一次、每天或每周。关闭应用和电源任务提前60秒提醒，到时执行；取消仅跳过本次任务。
- 搜索、排序、批量管理计划、应用选择、立即运行、日志、统计、调试和 JSON 备份恢复。
- 电池/接电的屏幕关闭和睡眠设置、主题、五种强调色、三种语言、可选通知和登录启动。
- 宽窗口多栏布局；Mac 菜单栏左键开始/停止当前计时，右键打开快捷菜单。

Windows 下载 amd64/arm64 安装版或便携 EXE；Mac 下载 Universal DMG/ZIP。请校验 SHA256SUMS.txt。Mac 为临时签名，未经 Apple 公证；Windows 未经发布者签名。不要全局关闭系统安全机制。

Mac 临时启动：
```bash
bash -c 'set -o pipefail; curl -fsSL "https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/RUN_MAC_LATEST_TEMP.sh?t=$(date +%s)" | bash'
```
支持已通过测试但尚未发布的 CI 构建（可能需要登录 gh 或本地 Swift 编译器）。Cmd+Q 完全退出后清理临时文件，关闭窗口仅隐藏。配置保存在本地；任务需要应用与登录会话持续运行。

Stable 发布须通过原生构建、集成和界面测试。真实电源操作、登录、菜单栏合成及 Windows ARM64/Intel Mac 运行仍需设备验证。详见[越南语说明](../../README.md)。[MIT](../../LICENSE)。
