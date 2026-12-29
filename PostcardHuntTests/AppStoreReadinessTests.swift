import XCTest
@testable import PostcardHunt

/// Guards the App Store submission requirements that live in the bundle:
/// the privacy manifest (UserDefaults requires reason CA92.1), the permission
/// usage strings and the export-compliance declaration.
final class AppStoreReadinessTests: XCTestCase {
    func testPrivacyManifestIsBundledAndDeclaresUserDefaults() throws {
        let url = try XCTUnwrap(
            Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"),
            "PrivacyInfo.xcprivacy is missing from the app bundle"
        )
        let data = try Data(contentsOf: url)
        let plist = try XCTUnwrap(
            try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        )

        XCTAssertEqual(plist["NSPrivacyTracking"] as? Bool, false)
        let collected = plist["NSPrivacyCollectedDataTypes"] as? [Any]
        XCTAssertEqual(collected?.count ?? 0, 0, "The app does not collect data")

        let accessed = try XCTUnwrap(plist["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
        let userDefaults = accessed.first {
            ($0["NSPrivacyAccessedAPIType"] as? String) == "NSPrivacyAccessedAPICategoryUserDefaults"
        }
        let reasons = try XCTUnwrap(
            userDefaults?["NSPrivacyAccessedAPITypeReasons"] as? [String],
            "UserDefaults access must declare a reason"
        )
        XCTAssertTrue(reasons.contains("CA92.1"), "Expected the same-app UserDefaults reason CA92.1")
    }

    func testInfoPlistHasPermissionStringsAndExportCompliance() throws {
        let info = try XCTUnwrap(Bundle.main.infoDictionary)
        for key in ["NSCameraUsageDescription", "NSPhotoLibraryUsageDescription", "NSLocationWhenInUseUsageDescription"] {
            let value = info[key] as? String ?? ""
            XCTAssertFalse(value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Missing \(key)")
        }
        XCTAssertEqual(info["ITSAppUsesNonExemptEncryption"] as? Bool, false)
        XCTAssertEqual(info["CFBundleDisplayName"] as? String, "Postcard Hunt")
    }
}
