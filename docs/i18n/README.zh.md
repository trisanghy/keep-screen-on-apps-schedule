# Keep Screen On – Apps Schedule

**原生 v2 测试版：** Windows 使用 Go/Win32，macOS 13+ 使用 SwiftUI/AppKit，不再包含 Electron。[发行状态](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases) · [构建状态](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions)。下面的 Electron 说明为历史资料；原生设置单独存储，需重新创建计划。安装包和截图等待 CI 成功。

**🌐 语言** · [Tiếng Việt](../../README.md) · [English](README.en.md) · [简体中文](README.zh.md)

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](../../LICENSE)

适用于 Windows 11 和 macOS 的桌面亮屏及任务计划工具。[下载预发行版](https://github.com/trisanghy/keep-screen-on-apps-schedule/releases) · [构建记录](https://github.com/trisanghy/keep-screen-on-apps-schedule/actions) · [更新日志](../../CHANGELOG.md)。

在屏幕页面选择15、30、60、120分钟，或输入1–10080分钟；也可选择无限制，点击开始。停止后恢复系统电源管理。

在计划任务页面选择打开或关闭应用、关机、睡眠、重启；选择应用及本地时间，设置一次、每天或每周执行。关闭应用和电源任务可在60秒内取消。请提前保存文件，系统权限或未保存文件提示可能阻止执行。历史记录仅表明已发送请求。

关闭窗口后仍在后台运行；通过 Windows 托盘或 macOS 菜单栏重新打开或退出。应用退出或电脑关机时无法执行计划，超过60秒的过期任务会跳过，不支持唤醒。设置支持三种语言、深色、浅色和系统主题、登录时启动。

Windows 可使用安装版或便携 EXE；macOS 使用 DMG 或 ZIP。测试版未签名，请核对校验值，不要关闭系统安全保护。源码构建：Node.js 22+，npm install、npm test、npm start、npm run dist。

## macOS 安装故障

如果提示应用已损坏，请重新下载官方 DMG、核对 SHA-256、复制到 Applications 并检查签名。如果仅为未公证警告，且确认来源可信，可在隐私与安全性中选择仍要打开。详见[故障排除指南](../../README.md#macos-báo-app-is-damaged-and-cant-be-opened)。不要绕过恶意软件警告或无效签名。[Apple 官方说明](https://support.apple.com/en-us/102445)。

## 许可证

[MIT 许可证](../../LICENSE)：允许使用、修改及分发（包括商业用途），须保留版权和许可声明。不提供担保。第三方组件遵循各自许可证。
