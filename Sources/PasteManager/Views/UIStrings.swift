import Foundation

/// 本地化 UI 文案的唯一入口。键名与三份 Localizable.strings 对齐，
/// 由 Scripts/check_strings_parity.sh 守门；调用点零改动。
enum UIStrings {
    private static func localized(_ key: String) -> String {
        NSLocalizedString(key, bundle: .main, comment: "")
    }

    public static var appName: String { localized("appName") }

    public static var showHistory: String { localized("showHistory") }

    public static var pause: String { localized("pause") }

    public static var resume: String { localized("resume") }

    public static var settings: String { localized("settings") }

    public static var clearHistory: String { localized("clearHistory") }

    public static var quit: String { localized("quit") }

    public static var aboutMenu: String { localized("aboutMenu") }

    public static var editMenu: String { localized("editMenu") }

    public static var cut: String { localized("cut") }

    public static var copyMenu: String { localized("copyMenu") }

    public static var pasteMenu: String { localized("pasteMenu") }

    public static var selectAll: String { localized("selectAll") }

    public static var pinnedSection: String { localized("pinnedSection") }

    public static var todaySection: String { localized("todaySection") }

    public static var earlierSection: String { localized("earlierSection") }

    public static var badgeRTF: String { localized("badgeRTF") }

    public static var onboardingTitle: String { localized("onboardingTitle") }

    public static var onboardingBody: String { localized("onboardingBody") }

    public static var startRecording: String { localized("startRecording") }

    public static var launchAtLogin: String { localized("launchAtLogin") }

    public static var onboardingPrivacyCardTitle: String { localized("onboardingPrivacyCardTitle") }

    public static var onboardingPrivacyLines: String { localized("onboardingPrivacyLines") }

    public static var onboardingLoginHint: String { localized("onboardingLoginHint") }

    public static var searchPlaceholder: String { localized("searchPlaceholder") }

    public static var all: String { localized("all") }

    public static var text: String { localized("text") }

    public static var image: String { localized("image") }

    public static var emptyHistory: String { localized("emptyHistory") }

    public static var noSelection: String { localized("noSelection") }

    public static var unknownSource: String { localized("unknownSource") }

    public static var pinned: String { localized("pinned") }

    public static var pin: String { localized("pin") }

    public static var unpin: String { localized("unpin") }

    public static var delete: String { localized("delete") }

    public static var copied: String { localized("copied") }

    public static var copyFailed: String { localized("copyFailed") }

    public static var pasteFailed: String { localized("pasteFailed") }

    public static var sensitiveIgnored: String { localized("sensitiveIgnored") }

    public static var oversizedIgnored: String { localized("oversizedIgnored") }

    public static var historyError: String { localized("historyError") }

    public static var settingsSaveFailed: String { localized("settingsSaveFailed") }

    public static var hotKeyFailed: String { localized("hotKeyFailed") }

    public static var loginItemFailed: String { localized("loginItemFailed") }

    public static var missingImage: String { localized("missingImage") }

    public static var missingImageRow: String { localized("missingImageRow") }

    public static var clearTitle: String { localized("clearTitle") }

    public static var clearMessage: String { localized("clearMessage") }

    public static var confirmClear: String { localized("confirmClear") }

    public static var cancel: String { localized("cancel") }

    public static var recordingSection: String { localized("recordingSection") }

    public static var recordingStatus: String { localized("recordingStatus") }

    public static var hotKeySection: String { localized("hotKeySection") }

    public static var hotKeyLabel: String { localized("hotKeyLabel") }

    public static var recordHotKey: String { localized("recordHotKey") }

    public static var recordingHotKey: String { localized("recordingHotKey") }

    public static var resetHotKey: String { localized("resetHotKey") }

    public static var invalidHotKey: String { localized("invalidHotKey") }

    public static var retentionSection: String { localized("retentionSection") }

    public static var retentionDays: String { localized("retentionDays") }

    public static var retentionCount: String { localized("retentionCount") }

    public static var retentionImageBytes: String { localized("retentionImageBytes") }

    public static var pinnedUsage: String { localized("pinnedUsage") }

    public static var exclusionSection: String { localized("exclusionSection") }

    public static var exclusionHelp: String { localized("exclusionHelp") }

    public static var addBundleID: String { localized("addBundleID") }

    public static var add: String { localized("add") }

    public static var permissionSection: String { localized("permissionSection") }

    public static var permissionRequired: String { localized("permissionRequired") }

    public static var accessibilityGrantedDetail: String { localized("accessibilityGrantedDetail") }

    public static var accessibilityStep1: String { localized("accessibilityStep1") }

    public static var accessibilityStep2: String { localized("accessibilityStep2") }

    public static var accessibilityStep3: String { localized("accessibilityStep3") }

    public static var accessibilityGranted: String { localized("accessibilityGranted") }

    public static var accessibilityDenied: String { localized("accessibilityDenied") }

    public static var requestAccessibility: String { localized("requestAccessibility") }

    public static var openAccessibility: String { localized("openAccessibility") }

    public static var privacySection: String { localized("privacySection") }

    public static var privacyDetails: String { localized("privacyDetails") }

    // MARK: 格式化文案（带位置参数）

    public static func entrySize(width: String, height: String, bytes: String) -> String {
        String(format: localized("entrySizeFormat"), width, height, bytes)
    }

    public static func retentionDaysLabel(_ days: Int) -> String {
        String(format: localized("retentionDaysUnit"), "\(days)")
    }

    public static func retentionCountLabel(_ count: Int) -> String {
        String(format: localized("retentionCountUnit"), "\(count)")
    }

    public static func pinnedUsageLabel(entries: String, bytes: String) -> String {
        String(format: localized("pinnedUsageFormat"), entries, bytes)
    }

    public static var footerHints: String { localized("footerHints") }

}
