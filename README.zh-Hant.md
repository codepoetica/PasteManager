# PasteManager

[![CI](https://github.com/codepoetica/PasteManager/actions/workflows/ci.yml/badge.svg)](https://github.com/codepoetica/PasteManager/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/codepoetica/PasteManager)](https://github.com/codepoetica/PasteManager/releases/latest)
[![Tests](https://img.shields.io/badge/tests-verified%20in%20CI-brightgreen)](docs/verification-results.md)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
![Platform](https://img.shields.io/badge/platform-macOS%2013%2B%20Universal-blue)

> 本地優先的 macOS 剪貼簿歷史——**每次發布都帶測試對賬與 SHA-256**，誠實到每一個 NOT VERIFIED。

[English](README.md) | [简体中文](README.zh-CN.md) | 繁體中文

> 本文件為簡體中文版（canonical）的繁體中文改寫，用詞遵循台灣慣例；如有出入，以英文版為準。

![PasteManager 歷史面板](assets/screenshots/demo-zh-Hant.gif)

PasteManager 記錄新複製的文字、RTF 和圖片；提供字面搜尋與預覽；並可將選中條目貼回之前活躍的應用程式。

## 安裝

**Homebrew**（雙架構，Intel + Apple Silicon）：

```bash
brew tap codepoetica/tap
brew trust codepoetica/tap
brew install --cask pastemanager
```

**手動安裝**：從 [Releases](https://github.com/codepoetica/PasteManager/releases/latest) 下載 universal zip，核對發布說明中的 SHA-256，將 `PasteManager.app` 拷貝到 `/Applications`。首次啟動需右鍵 → 打開（ad hoc 簽名——詳見[發布與安裝](#發布與安裝)）。

**從原始碼建置**：見[從原始碼建置](#從原始碼建置)。

**作者：** Hexdrift  
**授權條款：** MIT —— 見 `LICENSE`。

PasteManager 由個人維護。歡迎提交 bug 回報和有針對性的建議；不提供支援 SLA 或正式的社群治理機制。

## 從原始碼建置

在專案根目錄執行。環境需求：macOS 13+、Apple Swift 5.8 以及 Command Line Tools。CLT 建置路徑不需要第三方依賴，也不需要完整安裝 Xcode。

```bash
bash Scripts/run_tests.sh
bash Scripts/build_app.sh
codesign --verify --deep --strict --verbose=2 dist/PasteManager.app
open dist/PasteManager.app
```

建置產出 **Universal 二進位（Intel + Apple Silicon）、ad hoc 簽名**的應用程式，未經公證。Apple Silicon slice 已在 M1 真機上驗證。

## 發布與安裝

發布的 universal zip（v0.2.2 及之後）包含雙架構應用與 SHA-256 校驗和。它沒有 Developer ID 簽名，也未經公證；如果你需要完全可控的信任路徑，請自行審查原始碼並建置。不要為了安裝而全域關閉 macOS 的安全控制。

安裝本地驗證過的建置時，將 `dist/PasteManager.app` 拷貝到 `/Applications/PasteManager.app`。倉庫準備和應用更新不會自動修改已安裝的副本。

`Package.swift` 同時為完整 Xcode/SwiftPM 環境提供。目前選擇的 CLT 安裝無法執行 `swift test`，因為 SwiftPM 找不到 `MacOSX.platform`/XCTest。因此 `Scripts/run_tests.sh` 透過小型的 XCTest 相容斷言 shim 與明確的測試註冊表（`Tests/CLTTestRunner.swift`）編譯相同的測試檔案。新增測試必須在註冊表中登記。完整的 Apple XCTest/SwiftPM 執行已在 CI 的 arm64 runner 上驗證。參見 [SwiftPM issue #7480](https://github.com/swiftlang/swift-package-manager/issues/7480)。

## 首次啟動與權限

1. 啟動應用程式。它會出現在選單列與 Dock 中。
2. 閱讀引導隱私說明並點擊**開始記錄**。已有的剪貼簿內容不會被匯入。
3. 可在設定中開啟登入時啟動。預設關閉，且永不覆蓋暫停狀態。
4. 自動貼上需要輔助使用權限。沒有該權限時，記錄、搜尋、預覽、僅拷貝和刪除仍然可用。可透過設定中的按鈕請求權限或打開系統設定。

## 快速鍵與操作

- 全域喚起：預設 `Option + Shift + V`，可在設定中自訂。
- 上/下：選擇條目。
- Return：拷貝、恢復之前的應用程式，並發送一次 `Command + V`。
- `Command + Return`：僅拷貝。
- Delete：未在搜尋框編輯時，刪除選中條目。
- `Command + P`：切換釘選。
- Escape、點擊面板外部或全域快速鍵：關閉面板。
- 滑鼠單擊選取；雙擊貼上。
- 暫停/恢復、設定、清除歷史和結束都可在選單列選單與 Dock 選單中使用。

關閉面板或設定不會結束記錄。請使用**結束 PasteManager** 結束應用程式。

## 資料、保留與隱私

- 資料目錄：`~/Library/Application Support/PasteManager`。
- SQLite 儲存文字/RTF 和中繼資料；原始圖片以獨立的內容定址檔案儲存。
- 預設值：保留 30 天、1000 筆未釘選條目、500 MB 未釘選圖片資料。
- 釘選條目不參與自動清理。「清除歷史」會在確認後刪除應用的全部歷史（包括釘選條目）；它不會修改目前系統剪貼簿。
- 純文字和 RTF 各自限制為每條 10 MB；圖片限制為 100 MB。
- 常見密碼管理器預設透過可編輯的 Bundle ID 規則排除。帶有隱藏、瞬時、自動產生標記的剪貼簿內容會被獨立拒絕。
- 來源歸屬是盡力而為，允許未知來源。它不是有保證的安全邊界。
- 應用層沒有資料庫加密。請使用 macOS 帳戶隔離和 FileVault。
- 刪除是一般檔案系統刪除，不保證實體安全抹除。
- 歷史記錄被排除在系統備份之外。不提供匯入/匯出或復原功能。
- 日誌不會有意包含剪貼簿內容、RTF、圖片、搜尋詞或內容雜湊。
- 沒有帳號、雲端同步、網路服務、分析統計或自動更新。

## 監控限制

應用程式每 300 ms 輪詢一次 `NSPasteboard.changeCount`。輪詢間隔之間的中間複製可能被錯過。啟動、開始記錄、恢復和清除歷史都會建立全新基線，從不回填已有的剪貼簿內容。暫停狀態在重啟後保持。

當同一個剪貼簿條目同時包含實際圖片位元組和文字時，PasteManager 會保留圖片作為唯一歷史條目；否則保留文字/RTF。

## 架構與驗證

- `PasteManagerCore`：模型、校驗、設定、SQLite、保留策略、監控狀態和貼上協調。
- `PasteManager`：AppKit/SwiftUI 適配層、選單列、Dock 整合、面板、快速鍵、登入項、權限和在地化介面（簡體中文 / 繁體中文 / English）。
- `docs/verification-results.md`：實際結果與剩餘 NOT VERIFIED 項。
- `CHANGELOG.md`：發布歷史與已知限制。
- `SECURITY.md`：私密、剪貼簿安全的漏洞回報渠道。
- `LICENSE`：MIT 授權條款與 Hexdrift 版權。

效能目標：搜尋回應低於 100 ms，預設規模下平均閒置輪詢 CPU 佔用低於 1%。僅憑編譯無法證明這些目標或任何真實的 UI/系統整合。
