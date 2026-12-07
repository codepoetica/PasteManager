# PasteManager

[![CI](https://github.com/codepoetica/PasteManager/actions/workflows/ci.yml/badge.svg)](https://github.com/codepoetica/PasteManager/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/codepoetica/PasteManager)](https://github.com/codepoetica/PasteManager/releases/latest)
[![Tests](https://img.shields.io/badge/tests-verified%20in%20CI-brightgreen)](docs/verification-results.md)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%2013%2B%20Universal-blue)

> 本地优先的 macOS 剪贴板历史——**每次发布都带测试对账与 SHA-256**，诚实到每一个 NOT VERIFIED。

[English](README.md) | 简体中文

> 本文档为英文版（canonical）的简体中文翻译，可能滞后于最新改动；如有出入，以英文版为准。

![PasteManager 历史面板](assets/screenshots/panel-light.png)

![面板演示：唤起、导航、搜索](assets/screenshots/demo.gif)

PasteManager 记录新复制的文本、RTF 和图片；提供字面搜索与预览；并可将选中条目粘贴回之前活跃的应用。

## 安装

**Homebrew**（双架构，Intel + Apple Silicon）：

```bash
brew tap codepoetica/tap
brew trust codepoetica/tap
brew install --cask pastemanager
```

**手动安装**：从 [Releases](https://github.com/codepoetica/PasteManager/releases/latest) 下载 universal zip，核对发布说明中的 SHA-256，将 `PasteManager.app` 拷贝到 `/Applications`。首次启动需右键 → 打开（ad hoc 签名——详见[分发与安装](#分发与安装)）。

**从源码构建**：见[从源码构建](#从源码构建)。

**作者：** Hexdrift  
**许可证：** MIT —— 见 `LICENSE`。

PasteManager 由个人维护。欢迎提交 bug 报告和有针对性的建议；不提供支持 SLA 或正式的社区治理机制。

## 从源码构建

在项目根目录运行。环境要求：macOS 13+、Apple Swift 5.8 以及 Command Line Tools。CLT 构建路径不需要第三方依赖，也不需要完整安装 Xcode。

```bash
bash Scripts/run_tests.sh
bash Scripts/build_app.sh
codesign --verify --deep --strict --verbose=2 dist/PasteManager.app
open dist/PasteManager.app
```

运行完整的本地检查，并生成带版本号、按架构命名的 zip 归档及 SHA-256 校验和：

```bash
bash Scripts/package_release.sh
```

归档产物写入 `dist/` 目录；打包过程不会推送或发布它。

当前构建是 **Universal 双架构（Intel + Apple Silicon）、ad hoc 签名**的应用，未经公证。Apple Silicon slice 已在 CI 中完成编译和链接，但其在真实硬件上的运行行为尚未验证。

## 分发与安装

v0.2.2 及之后的发布归档包含 Universal 双架构（Intel + Apple Silicon）、ad hoc 签名的应用和 SHA-256 校验和；v0.2.1 及更早的归档仅含 x86_64。它没有 Developer ID 签名，也未经公证；如果你需要完全可控的信任路径，请自行审查源码并从源码构建。不要为了安装它而全局关闭 macOS 的安全控制。

安装本地验证过的构建时，将 `dist/PasteManager.app` 拷贝到 `/Applications/PasteManager.app`。仓库准备和应用更新不会自动修改已安装的副本。

仓库同时提供 `Package.swift` 供完整 Xcode/SwiftPM 环境使用。当前选择的 CLT 安装无法运行 `swift test`，因为 SwiftPM 找不到 `MacOSX.platform`/XCTest。因此 `Scripts/run_tests.sh` 通过一个小型的本地 XCTest 兼容断言垫片（shim）和显式测试注册表（`Tests/CLTTestRunner.swift`）编译同样的 XCTest 风格测试文件。新增测试必须在注册表中登记。完整的 Apple XCTest/SwiftPM 执行在本机尚未验证。参见 [SwiftPM issue #7480](https://github.com/swiftlang/swift-package-manager/issues/7480)。

## 首次启动与权限

1. 启动应用。它会出现在菜单栏和 Dock 中。
2. 阅读引导隐私说明并点击**开始记录**。已有的剪贴板内容不会被导入。
3. 可在设置中开启登录自启动。默认关闭，且永远不会覆盖暂停状态。
4. 自动粘贴需要辅助功能（Accessibility）权限。没有该权限时，记录、搜索、预览、仅复制和删除仍然可用。可通过设置中的按钮请求权限或打开系统设置。

## 快捷键与操作

- 全局唤起：默认 `Option + Shift + V`，可在设置中自定义。
- 上/下：选择条目。
- 回车：复制、恢复之前的应用，并发送一次 `Command + V`。
- `Command + Return`：仅复制。
- Delete：未在搜索框编辑时，删除选中条目。
- `Command + P`：切换置顶。
- Escape、点击面板外部或全局快捷键：关闭面板。
- 鼠标单击选中；双击粘贴。
- 暂停/恢复、设置、清空历史和退出都可在菜单栏菜单和 Dock 菜单中使用。
- `Command + Q`：通过应用菜单退出。

关闭面板或设置不会退出记录。请使用**退出 PasteManager** 退出应用。

## 数据、保留与隐私

- 数据目录：`~/Library/Application Support/PasteManager`。
- SQLite 存储文本/RTF 和元数据；原始图片以独立的内容寻址文件存储。
- 默认值：保留 30 天、1000 条未置顶条目、500 MB 未置顶图片数据。
- 置顶条目不参与自动清理。「清空历史」会在确认后删除应用的全部历史（包括置顶条目）；它不会改动当前系统剪贴板。
- 纯文本和 RTF 各自限制为每条 10 MB；图片限制为 100 MB。
- 常见密码管理器默认通过可编辑的 Bundle ID 规则排除。带有隐藏（concealed）、瞬时（transient）、自动生成（auto-generated）标记的剪贴板内容会被独立拒绝。
- 来源归属是尽力而为，允许未知来源。它不是有保证的安全边界。
- 应用层没有数据库加密。请使用 macOS 账户隔离和 FileVault。
- 删除是普通文件系统删除，不保证物理安全擦除。
- 历史记录被排除在系统备份之外。不提供导入/导出或恢复功能。
- 日志不会有意包含剪贴板正文、RTF、图片、搜索词或内容哈希。
- 没有账号、云同步、网络服务、分析统计或自动更新。

## 监控限制

应用每 300 ms 轮询一次 `NSPasteboard.changeCount`。轮询间隔之间的中间复制可能被错过。启动、开始记录、恢复和清空历史都会建立全新基线，从不回填已有的剪贴板内容。暂停状态在重启后保持。

当同一个剪贴板条目同时包含实际图片字节和文本时，PasteManager 会保留图片作为唯一历史条目；否则保留文本/RTF。

## 架构与验证

- `PasteManagerCore`：模型、校验、设置、SQLite、保留策略、监控状态和粘贴协调。
- `PasteManager`：AppKit/SwiftUI 适配层、菜单栏、Dock 集成、面板、快捷键、登录项、权限和中文界面。
- `README.zh-CN.md`：本 README 的简体中文翻译版。
- `docs/paste-manager-spec.md`：已确认的行为和非目标。
- `docs/superpowers/plans/2026-12-05-paste-manager.md`：实现计划。
- `docs/manual-verification.md`：手工验证清单。
- `docs/verification-results.md`：实际结果与剩余 NOT VERIFIED 项。
- `CHANGELOG.md`：发布历史与已知限制。
- `SECURITY.md`：私密、剪贴板安全的漏洞报告渠道。
- `LICENSE`：MIT 许可证与 Hexdrift 版权。

性能目标：搜索响应低于 100 ms，默认规模下平均空闲轮询 CPU 占用低于 1%。仅凭编译无法证明这些目标，也无法证明任何真实的 UI/系统集成。
