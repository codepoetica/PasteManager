import Foundation

public enum SettingsError: Error, Equatable {
    case invalidRetention
    case invalidHotKey
}

public enum RecordingState: String, Codable {
    case notStarted
    case recording
    case paused
}

public struct RetentionSettings: Codable, Equatable {
    public static let ageChoices = [7, 30, 90]
    public static let entryCountChoices = [100, 500, 1000, 5000]
    public static let imageByteChoices: [Int64] = [100, 500, 1024, 5120].map { $0 * 1024 * 1024 }

    public let ageDays: Int
    public let maximumEntries: Int
    public let maximumImageBytes: Int64

    public init(ageDays: Int, maximumEntries: Int, maximumImageBytes: Int64) throws {
        guard Self.ageChoices.contains(ageDays),
              Self.entryCountChoices.contains(maximumEntries),
              Self.imageByteChoices.contains(maximumImageBytes) else {
            throw SettingsError.invalidRetention
        }
        self.ageDays = ageDays
        self.maximumEntries = maximumEntries
        self.maximumImageBytes = maximumImageBytes
    }

    public static let standard = try! RetentionSettings(
        ageDays: 30,
        maximumEntries: 1000,
        maximumImageBytes: 500 * 1024 * 1024
    )

    private enum CodingKeys: String, CodingKey {
        case ageDays, maximumEntries, maximumImageBytes
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        do {
            try self.init(
                ageDays: values.decode(Int.self, forKey: .ageDays),
                maximumEntries: values.decode(Int.self, forKey: .maximumEntries),
                maximumImageBytes: values.decode(Int64.self, forKey: .maximumImageBytes)
            )
        } catch {
            throw DecodingError.dataCorruptedError(
                forKey: .ageDays,
                in: values,
                debugDescription: "Invalid retention choice"
            )
        }
    }
}

public struct HotKeyChord: Codable, Equatable {
    public static let commandModifier: UInt32 = 256
    public static let shiftModifier: UInt32 = 512
    public static let optionModifier: UInt32 = 2048
    public static let controlModifier: UInt32 = 4096

    public let keyCode: UInt32
    public let carbonModifiers: UInt32

    public init(keyCode: UInt32, carbonModifiers: UInt32) throws {
        let allowed = Self.commandModifier | Self.shiftModifier | Self.optionModifier | Self.controlModifier
        let nonShift = Self.commandModifier | Self.optionModifier | Self.controlModifier
        guard carbonModifiers & ~allowed == 0, carbonModifiers & nonShift != 0 else {
            throw SettingsError.invalidHotKey
        }
        self.keyCode = keyCode
        self.carbonModifiers = carbonModifiers
    }

    public static let defaultInvocation = try! HotKeyChord(
        keyCode: 9,
        carbonModifiers: optionModifier | shiftModifier
    )

    private enum CodingKeys: String, CodingKey {
        case keyCode, carbonModifiers
    }

    public init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        do {
            try self.init(
                keyCode: values.decode(UInt32.self, forKey: .keyCode),
                carbonModifiers: values.decode(UInt32.self, forKey: .carbonModifiers)
            )
        } catch {
            throw DecodingError.dataCorruptedError(
                forKey: .carbonModifiers,
                in: values,
                debugDescription: "Invalid hotkey modifiers"
            )
        }
    }
}

public struct AppSettings: Codable, Equatable {
    public var recordingState: RecordingState
    public var retention: RetentionSettings
    public var hotKeyChord: HotKeyChord
    public var excludedBundleIDs: Set<String>
    public var launchAtLogin: Bool

    public init(
        recordingState: RecordingState,
        retention: RetentionSettings,
        hotKeyChord: HotKeyChord,
        excludedBundleIDs: Set<String>,
        launchAtLogin: Bool
    ) {
        self.recordingState = recordingState
        self.retention = retention
        self.hotKeyChord = hotKeyChord
        self.excludedBundleIDs = excludedBundleIDs
        self.launchAtLogin = launchAtLogin
    }

    public static var standard: AppSettings {
        AppSettings(
            recordingState: .notStarted,
            retention: .standard,
            hotKeyChord: .defaultInvocation,
            excludedBundleIDs: SettingsStore.defaultExcludedBundleIDs,
            launchAtLogin: false
        )
    }
}
