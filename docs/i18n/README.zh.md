# Keep Screen On – Apps Schedule

## 🌐 Languages / Ngôn ngữ

[**🇻🇳 Tiếng Việt**](https://github.com/trisanghy/keep-screen-on-apps-schedule/blob/main/README.md) · [**🇬🇧 English**](https://github.com/trisanghy/keep-screen-on-apps-schedule/blob/main/docs/i18n/README.en.md) · [**🇨🇳 简体中文**](https://github.com/trisanghy/keep-screen-on-apps-schedule/blob/main/docs/i18n/README.zh.md)

## 一条命令安装或更新

更新前退出应用。无需额外工具。下载 Stable、验证 SHA-256、安装、创建桌面快捷方式并打开应用。macOS 权限需手动确认。32 位 Windows 使用 Legacy 版本。

**macOS — Terminal**

```bash
/bin/bash -c 'set -e; p=$(mktemp); trap "rm -f \"$p\"" EXIT; curl -fsSL https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_MAC_STABLE.sh -o "$p"; /bin/bash "$p"'
```

**Windows — CMD / PowerShell**

```bat
powershell.exe -NoProfile -Command "& ([scriptblock]::Create((Invoke-WebRequest -UseBasicParsing 'https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_WINDOWS_STABLE.ps1').Content))"
```

[Stable Releases](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/latest)


[Tiếng Việt](../../README.md) · [English](README.en.md) · [简体中文](README.zh.md)

**需要时让屏幕保持常亮，让电脑按你的计划运行。** 无论是演示文稿、下载文件还是等待长时间任务完成，你都可以保持屏幕常亮、定时打开或关闭应用，并管理电源设置。Windows 10/11 版采用 Go/Win32，macOS 13+ 版采用 SwiftUI/AppKit，不需要 Electron，也无需注册账号。[最新稳定版](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/latest) · [更新日志](../../CHANGELOG.md) · [MIT](../../LICENSE)

<a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-screen.png" alt="稳定版 2.0.2 macOS 宽窗口真实截图" width="1000"></a>

### macOS 电源卡片 — 稳定版 2.0.2

电池与接电设置、屏幕关闭与睡眠控制，以及独立关机计划。截图来自发布 CI，仍需在实体 Mac 上验证。

<a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-lang-2.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-lang-2.png" alt="macOS 电源卡片 — 稳定版 2.0.2" width="1000"></a>

[越南语](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-lang-0.png) · [英语](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-lang-1.png) · [中文](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-lang-2.png) · [浅色主题](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-wide-light.png) · [紧凑窗口](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/02-power-card-compact.png)

[macOS visual JSON](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-visual.json) · [Windows visual JSON](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/windows-visual.json)


## 下载与安装

| 平台 | 安装版 | 便携版 |
|---|---|---|
| Windows x64 | [Setup](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-amd64-Setup.exe) | [EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-amd64-Portable.exe) · [ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-amd64-Portable.zip) |
| Windows ARM64 | [Setup](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-arm64-Setup.exe) | [EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-arm64-Portable.exe) · [ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-arm64-Portable.zip) |
| macOS 13+ Apple Silicon / Intel | [Universal DMG](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-mac-universal.dmg) | [Universal ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/Keep-Screen-On-2.0.2-mac-universal.zip) |

[稳定版 2.0.2](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v2.0.2) · [SHA-256 校验文件](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/SHA256SUMS.txt)。

### macOS 一条命令安装

```bash
bash -c 'set -o pipefail; curl -fsSL "https://raw.githubusercontent.com/trisanghy/keep-screen-on-apps-schedule/main/scripts/INSTALL_MAC_STABLE.sh?t=$(date +%s)" | bash'
```

自动选择最新正式稳定版（不使用 Beta 或 CI 工件）、校验 SHA-256、版本及应用签名，安装到 Applications 并启动。无需 Homebrew、GitHub CLI 或编译器。若 /Applications 不可写，新安装使用 ~/Applications。更新前请完全退出应用；安装后应用保留，仅清理临时文件。也可手动将 DMG 内的应用拖到 Applications。

Windows 使用 Setup 安装或直接运行便携 EXE。Windows 未经发布者签名，Mac 为临时签名且未经 Apple 公证。请验证校验值，不要全局关闭系统安全机制。


**测试状态：** v2.0.2 仍为已发布的稳定版。main 分支的计划日期本地化改动正在单独测试，不属于 v2.0.2 安装包。[原生 CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/workflows/release.yml) · [功能测试](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/workflows/native-feature-tests.yml)。

## 旧版 Windows 兼容性预览

**v2.0.0-legacy.1 已发布。** 使用独立 Go 1.20.14 构建，目标为 Windows 7 SP1、8、8.1 及 32 位 Windows 10。提供旧版 DPI API 回退，修复 WOW64 跨位数应用识别及关闭问题。Windows 10/11 x64/ARM64 优先选择 Stable；不支持 XP/Vista。

| 架构 | 安装版 | 便携版 | ZIP |
|---|---|---|---|
| **x86 / 32-bit** | [Setup EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-386-Setup.exe) · 1.25 MB | [Portable EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-386-Portable.exe) · 2.62 MB | [ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-386-Portable.zip) · 1.21 MB |
| **x64 / 64-bit** | [Setup EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-amd64-Setup.exe) · 1.27 MB | [Portable EXE](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-amd64-Portable.exe) · 2.71 MB | [ZIP](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/Keep-Screen-On-2.0.0-legacy.1-amd64-Portable.zip) · 1.23 MB |

[Legacy 发布页](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/tag/v2.0.0-legacy.1) · [SHA-256](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/SHA256SUMS.txt) · [CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46696222382)

根据控制面板中的系统类型选择架构。自动查找应用需要 PowerShell 3+（建议 5.1），也可手动选择 EXE。旧操作系统及 Go 1.20 已停止常规安全更新。现代 Windows CI 上两个架构各通过 98 项界面/功能检查，四种跨位数定时打开/关闭组合均通过。**尚未验证 Windows 7/8/8.1 实机运行。**

## 功能

- 保持亮屏 15/30/60/120 分钟、自定义 1–10080 分钟或无限制，显示倒计时和进度。
- 定时打开/关闭应用、睡眠、关机或重启；一次、每日或每周。关闭及电源任务提前60秒提醒，到时执行；取消仅跳过本次任务。立即执行关闭/电源任务也有60秒提醒。
- 应用选择、搜索、排序、修改、立即执行、批量删除、日志、状态统计和调试信息。
- 电池/接电的屏幕关闭及睡眠超时设置；登录启动、可选通知、三种语言、深浅色及系统主题、五种强调色。
- Windows 托盘、Mac 菜单栏、响应式宽窗口（1180×710 逻辑点）及 JSON 备份恢复。

## 真实界面截图

稳定版 2.0.2 CI 截图，并非效果图。

| 宽窗口 | Windows 10/11 | macOS |
|---|---|---|
| **屏幕** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-screen.png" alt="Windows 屏幕" width="480"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-screen.png" alt="macOS 屏幕" width="480"></a> |
| **任务计划** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-schedule.png" alt="Windows 任务计划" width="480"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-schedule.png" alt="macOS 任务计划" width="480"></a> |
| **设置** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-wide-settings.png" alt="Windows 设置" width="480"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/00-wide-settings.png" alt="macOS 设置" width="480"></a> |

<details>
<summary>紧凑窗口 · Windows / macOS</summary>

| | 屏幕 | 任务计划 | 设置 |
|---|---|---|---|
| Windows | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-screen.png" alt="Windows 屏幕" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-schedule.png" alt="Windows 任务计划" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/win32-settings.png" alt="Windows 设置" width="300"></a> |
| macOS | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-screen.png" alt="macOS 屏幕" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-schedule.png" alt="macOS 任务计划" width="300"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos-settings.png" alt="macOS 设置" width="300"></a> |

</details>


### Windows Stable 功能测试截图

| 应用选择 | 电源设置 | 浅色主题 |
|---|---|---|
| <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/12-picker-installed.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/12-picker-installed.png" alt="应用选择" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-power-editor.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/01-power-editor.png" alt="电源设置" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/29-light-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/29-light-screen.png" alt="浅色主题" width="320"></a> |

真实原生测试窗口，使用已发布 Stable EXE 的应用图标。

### Legacy 真实截图

| | 屏幕 | 任务计划 | 设置 |
|---|---|---|---|
| **x86** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-screen.png" alt="Legacy 386 屏幕" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-schedule.png" alt="Legacy 386 任务计划" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-win32-settings.png" alt="Legacy 386 设置" width="320"></a> |
| **x64** | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-screen.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-screen.png" alt="Legacy amd64 屏幕" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-schedule.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-schedule.png" alt="Legacy amd64 任务计划" width="320"></a> | <a href="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-settings.png"><img src="https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-win32-settings.png" alt="Legacy amd64 设置" width="320"></a> |

截图来自现代 Windows CI 中的实际发布版 EXE，并非 Windows 7/8 实机截图。

## 使用说明

选择预设或自定义时长后开始，停止即可释放亮屏权限。Mac 菜单栏左键切换当前保持亮屏设置，右键打开快捷菜单。关闭窗口仍在后台运行，Cmd+Q 或退出结束应用。

在任务计划中选择操作、所需应用、日期时间及重复方式，添加后可在列表中管理。关闭应用采用正常关闭请求，不强制终止。电源操作取决于权限及操作系统，请先保存工作。应用和登录会话必须持续运行，不会自动唤醒已睡眠或关机的设备。

电池/接电超时可分别调整，0 表示永不；macOS 可能要求管理员授权。JSON 恢复需确认并备份原配置。本地数据：Windows `%APPDATA%\KeepScreenOnNative\settings.json`；Mac `~/Library/Application Support/KeepScreenOnNative/settings.json`。旧 Electron 配置独立保存。

## 测试及开发

[稳定版 CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46895024855) 已通过原生构建、Windows x64/macOS 实际应用定时集成与界面测试。[Windows 报告](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/windows.json) · [Mac 报告](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.2/macos.json)。CI 拦截真实电源命令，物理电源操作、登录、菜单栏合成及 Windows ARM64/Intel Mac 运行仍需设备验证。

### Legacy 验证

[Legacy CI](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions/runs/46696222382) 已通过 Go 1.20.14 双架构构建、PowerShell 位数、安装器及 EXE 校验、196 次界面/功能检查（每个架构 98 项）。

| Keep Screen On | 目标应用 | CI 报告 |
|---|---|---|
| x86 | x86 | [PASS](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-target-386-integration.json) |
| x86 | x64 | [PASS](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-target-amd64-integration.json) |
| x64 | x86 | [PASS](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-target-386-integration.json) |
| x64 | x64 | [PASS](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-target-amd64-integration.json) |

| Legacy 验证 | 报告 |
|---|---|
| x86 · 98/98 通过 | [JSON](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-386-visual.json) |
| x64 · 98/98 通过 | [JSON](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases/download/v2.0.0-legacy.1/legacy-amd64-visual.json) |

尚未直接验证真实电源操作、实际屏幕熄灭、重启后登录、原生文件选择器/托盘菜单点击及错误弹窗视觉效果。Windows 7/8/8.1 实机运行尚未验证。

Windows Stable 使用 Go 1.23+ 和 NSIS；Legacy 使用独立 Go 1.20.14 兼容性构建；Mac 使用 Swift/Xcode 命令行工具、Python Pillow/CairoSVG 生成图标及 `bash scripts/build-mac.sh`。[工作流](../../.github/workflows/release.yml)。报告问题前验证下载并删除调试信息中的私人路径。[Issues](https://github.com/trisanghy/keep-screen-on-apps-schedule/issues) · [越南语详细说明](../../README.md)。
