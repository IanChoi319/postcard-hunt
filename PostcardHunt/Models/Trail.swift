import Foundation
import CoreLocation
import MapKit

struct TrailStop: Identifiable, Hashable, Codable {
    let id: String
    let number: Int
    let name: String
    let chineseName: String
    let kicker: String
    let clue: String
    let why: String
    let prompt: String
    let latitude: Double
    let longitude: Double
    let imageName: String

    var numberLabel: String { String(format: "%02d", number) }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var directionsURL: URL {
        var components = URLComponents(string: "https://maps.apple.com/")!
        components.queryItems = [
            URLQueryItem(name: "daddr", value: "\(latitude),\(longitude)"),
            URLQueryItem(name: "q", value: "\(name) \(chineseName)"),
            URLQueryItem(name: "dirflg", value: "w")
        ]
        return components.url!
    }
}

struct Trail: Identifiable, Hashable, Codable {
    let id: String
    let number: Int
    /// Country theme code (e.g. "HK"). Optional so older cached manifests and
    /// previously shipped builds keep decoding; the app falls back to the first theme.
    let countryCode: String?
    let city: String
    let title: String
    let chineseName: String
    let tagline: String
    let intro: String
    let distanceKm: Double
    let durationText: String
    let gradeText: String
    let startsAt: String
    let heroImageName: String
    /// Short label for the postage-stamp mark (comes from the manifest so new
    /// trails are not tied to a switch statement in the binary).
    let stampLabel: String
    let tips: [String]
    let stops: [TrailStop]
    let credits: [PhotoCredit]

    var numberLabel: String { String(format: "%03d", number) }
    var stopCount: Int { stops.count }

    /// A map region that comfortably contains every stop plus breathing room.
    var region: MKCoordinateRegion {
        let latitudes = stops.map(\.latitude)
        let longitudes = stops.map(\.longitude)
        guard let minLat = latitudes.min(), let maxLat = latitudes.max(),
              let minLon = longitudes.min(), let maxLon = longitudes.max() else {
            return MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 22.3305, longitude: 114.1620),
                span: MKCoordinateSpan(latitudeDelta: 0.015, longitudeDelta: 0.015)
            )
        }
        let latSpan = max((maxLat - minLat) * 1.55, 0.008)
        let lonSpan = max((maxLon - minLon) * 1.55, 0.008)
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2),
            span: MKCoordinateSpan(latitudeDelta: latSpan, longitudeDelta: lonSpan)
        )
    }

    /// Camera region for the full-screen map tab: zoomed out a little and
    /// shifted south so the header and bottom route panel don't cover the pins.
    var mapTabRegion: MKCoordinateRegion {
        let base = region
        let center = CLLocationCoordinate2D(
            latitude: base.center.latitude - base.span.latitudeDelta * 0.10,
            longitude: base.center.longitude
        )
        let span = MKCoordinateSpan(
            latitudeDelta: base.span.latitudeDelta * 1.45,
            longitudeDelta: base.span.longitudeDelta * 1.45
        )
        return MKCoordinateRegion(center: center, span: span)
    }
}
