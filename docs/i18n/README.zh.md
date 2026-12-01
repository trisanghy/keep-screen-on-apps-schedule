# Keep Screen On – Apps Schedule

[Tiếng Việt](../../README.md) · [English](README.en.md) · [简体中文](README.zh.md)

**保持亮屏、自动执行应用计划并管理电源设置。** Windows 11 使用 Go/Win32，macOS 13+ 使用 SwiftUI/AppKit，无 Electron 运行时，无需账号。[最新稳定版](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/latest) · [更新日志](../../CHANGELOG.md) · [MIT](../../LICENSE)

<a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/00-wide-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/00-wide-screen.png" alt="稳定版 2.0.0 macOS 宽窗口真实截图" width="1000"></a>

## 下载与安装

| 平台 | 安装版 | 便携版 |
|---|---|---|
| Windows x64 | [Setup](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-amd64-Setup.exe) | [EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-amd64-Portable.exe) |
| Windows ARM64 | [Setup](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-arm64-Setup.exe) | [EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-arm64-Portable.exe) |
| macOS 13+ Apple Silicon / Intel | [Universal DMG](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-mac-universal.dmg) | [Universal ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/Keep-Screen-On-2.0.0-mac-universal.zip) |

[稳定版 2.0.0](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v2.0.0) · [SHA-256 校验文件](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/SHA256SUMS.txt)。

### macOS 一条命令安装

```bash
bash -c 'set -o pipefail; curl -fsSL "https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_MAC_STABLE.sh?t=$(date +%s)" | bash'
```

自动选择最新正式稳定版（不使用 Beta 或 CI 工件）、校验 SHA-256、版本及应用签名，安装到 Applications 并启动。无需 Homebrew、GitHub CLI 或编译器。若 /Applications 不可写，新安装使用 ~/Applications。更新前请完全退出应用；安装后应用保留，仅清理临时文件。也可手动将 DMG 内的应用拖到 Applications。

Windows 使用 Setup 安装或直接运行便携 EXE。Windows 未经发布者签名，Mac 为临时签名且未经 Apple 公证。请验证校验值，不要全局关闭系统安全机制。

## 功能

- 保持亮屏 15/30/60/120 分钟、自定义 1–10080 分钟或无限制，显示倒计时和进度。
- 定时打开/关闭应用、睡眠、关机或重启；一次、每日或每周。关闭及电源任务提前60秒提醒，到时执行；取消仅跳过本次任务。立即执行关闭/电源任务也有60秒提醒。
- 应用选择、搜索、排序、修改、立即执行、批量删除、日志、状态统计和调试信息。
- 电池/接电的屏幕关闭及睡眠超时设置；登录启动、可选通知、三种语言、深浅色及系统主题、五种强调色。
- Windows 托盘、Mac 菜单栏、响应式宽窗口（1180×710 逻辑点）及 JSON 备份恢复。

## 真实界面截图

稳定版 2.0.0 CI 截图，并非效果图。

| 宽窗口 | Windows 11 | macOS |
|---|---|---|
| **屏幕** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/01-wide-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/01-wide-screen.png" alt="Windows 屏幕" width="480"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/00-wide-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/00-wide-screen.png" alt="macOS 屏幕" width="480"></a> |
| **任务计划** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/01-wide-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/01-wide-schedule.png" alt="Windows 任务计划" width="480"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/00-wide-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/00-wide-schedule.png" alt="macOS 任务计划" width="480"></a> |
| **设置** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/01-wide-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/01-wide-settings.png" alt="Windows 设置" width="480"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/00-wide-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/00-wide-settings.png" alt="macOS 设置" width="480"></a> |

<details>
<summary>紧凑窗口 · Windows / macOS</summary>

| | 屏幕 | 任务计划 | 设置 |
|---|---|---|---|
| Windows | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/win32-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/win32-screen.png" alt="Windows 屏幕" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/win32-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/win32-schedule.png" alt="Windows 任务计划" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/win32-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/win32-settings.png" alt="Windows 设置" width="300"></a> |
| macOS | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/macos-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/macos-screen.png" alt="macOS 屏幕" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/macos-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/macos-schedule.png" alt="macOS 任务计划" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/macos-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/macos-settings.png" alt="macOS 设置" width="300"></a> |

</details>

## 使用说明

选择预设或自定义时长后开始，停止即可释放亮屏权限。Mac 菜单栏左键切换当前保持亮屏设置，右键打开快捷菜单。关闭窗口仍在后台运行，Cmd+Q 或退出结束应用。

在任务计划中选择操作、所需应用、日期时间及重复方式，添加后可在列表中管理。关闭应用采用正常关闭请求，不强制终止。电源操作取决于权限及操作系统，请先保存工作。应用和登录会话必须持续运行，不会自动唤醒已睡眠或关机的设备。

电池/接电超时可分别调整，0 表示永不；macOS 可能要求管理员授权。JSON 恢复需确认并备份原配置。本地数据：Windows `%APPDATA%\KeepScreenOnNative\settings.json`；Mac `~/Library/Application Support/KeepScreenOnNative/settings.json`。旧 Electron 配置独立保存。

## 测试及开发

[稳定版 CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46688594323) 已通过原生构建、Windows x64/macOS 实际应用定时集成与界面测试。[Windows 报告](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/windows.json) · [Mac 报告](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0/macos.json)。CI 拦截真实电源命令，物理电源操作、登录、菜单栏合成及 Windows ARM64/Intel Mac 运行仍需设备验证。

Windows 使用 Go 1.23+ 和 NSIS；Mac 使用 Swift/Xcode 命令行工具、Python Pillow/CairoSVG 生成图标及 `bash scripts/build-mac.sh`。[工作流](../../.github/workflows/release.yml)。报告问题前验证下载并删除调试信息中的私人路径。[Issues](https://github.com/trisanghy/keep-screen-on-apps-schedule/issues) · [越南语详细说明](../../README.md)。
