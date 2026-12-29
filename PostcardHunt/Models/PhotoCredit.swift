import Foundation

/// Attribution for one reference photo. Credit data ships inside the trail
/// manifest so new photos arrive with their licence and source link attached.
struct PhotoCredit: Identifiable, Hashable, Codable {
    let id: String
    let imageName: String
    let subject: String
    let author: String
    let license: String
    let licenseURL: URL
    let sourceURL: URL
}
