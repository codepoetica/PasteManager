import Foundation
import XCTest
@testable import PasteManagerCore

final class SettingsStoreTests: XCTestCase {
    private func withStore(_ body: (SettingsStore, UserDefaults) throws -> Void) throws {
        let suite = "PasteManagerTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        try body(SettingsStore(userDefaults: defaults), defaults)
    }

    func testFirstLoadUsesSafeDefaults() throws {
        try withStore { store, _ in
            let settings = store.load()
            XCTAssertEqual(settings.recordingState, .notStarted)
            XCTAssertEqual(settings.retention, .standard)
            XCTAssertEqual(settings.hotKeyChord.keyCode, 9)
            XCTAssertEqual(settings.hotKeyChord.carbonModifiers, 2560)
            XCTAssertFalse(settings.launchAtLogin)
            XCTAssertEqual(settings.excludedBundleIDs, Set([
                "com.1password.1password", "com.agilebits.onepassword7",
                "com.bitwarden.desktop", "org.keepassxc.KeePassXC",
                "com.lastpass.LastPass", "com.dashlane.Dashlane",
                "in.sinew.Enpass-Desktop", "com.apple.keychainaccess"
            ]))
        }
    }

    func testPausedStateAndLaunchPreferencePersist() throws {
        try withStore { store, defaults in
            var settings = store.load()
            settings.recordingState = .paused
            settings.launchAtLogin = true
            try store.save(settings)

            let restored = SettingsStore(userDefaults: defaults).load()
            XCTAssertEqual(restored.recordingState, .paused)
            XCTAssertTrue(restored.launchAtLogin)
        }
    }

    func testRetentionAcceptsOnlyConfirmedChoices() throws {
        for days in [7, 30, 90] {
            for count in [100, 500, 1000, 5000] {
                for megabytes in [100, 500, 1024, 5120] {
                    XCTAssertNoThrow(try RetentionSettings(
                        ageDays: days,
                        maximumEntries: count,
                        maximumImageBytes: Int64(megabytes) * 1024 * 1024
                    ))
                }
            }
        }
        XCTAssertThrowsError(try RetentionSettings(ageDays: 31, maximumEntries: 1000, maximumImageBytes: 500 * 1024 * 1024))
        XCTAssertThrowsError(try RetentionSettings(ageDays: 30, maximumEntries: 1001, maximumImageBytes: 500 * 1024 * 1024))
        XCTAssertThrowsError(try RetentionSettings(ageDays: 30, maximumEntries: 1000, maximumImageBytes: 1))
    }

    func testHotKeyValidationAndPersistence() throws {
        XCTAssertThrowsError(try HotKeyChord(keyCode: 9, carbonModifiers: 0))
        XCTAssertThrowsError(try HotKeyChord(keyCode: 9, carbonModifiers: 512))
        XCTAssertThrowsError(try HotKeyChord(keyCode: 9, carbonModifiers: 2048 | 1))

        let malformed = "{\"keyCode\":9,\"carbonModifiers\":512}".data(using: .utf8)!
        XCTAssertThrowsError(try JSONDecoder().decode(HotKeyChord.self, from: malformed))

        try withStore { store, _ in
            var settings = store.load()
            settings.hotKeyChord = try HotKeyChord(keyCode: 9, carbonModifiers: 2048 | 256)
            try store.save(settings)
            XCTAssertEqual(store.load().hotKeyChord, settings.hotKeyChord)
            settings.hotKeyChord = .defaultInvocation
            try store.save(settings)
            XCTAssertEqual(store.load().hotKeyChord.carbonModifiers, 2560)
        }
    }

    func testExcludedApplicationsAreEditable() throws {
        try withStore { store, _ in
            var settings = store.load()
            settings.excludedBundleIDs.remove("com.lastpass.LastPass")
            settings.excludedBundleIDs.insert("com.example.PrivateVault")
            try store.save(settings)

            let restored = store.load()
            XCTAssertFalse(restored.excludedBundleIDs.contains("com.lastpass.LastPass"))
            XCTAssertTrue(restored.excludedBundleIDs.contains("com.example.PrivateVault"))
        }
    }
}
