import Foundation
import CoreLocation
import Combine

final class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published private(set) var userLocation: CLLocation?

    private let manager = CLLocationManager()
    private var wantsLocation = false

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        manager.distanceFilter = 5
        authorizationStatus = manager.authorizationStatus
    }

    /// Ask once, then keep the trail distance fresh.
    func requestPermissionAndStart() {
        wantsLocation = true
        switch manager.authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
            manager.startUpdatingLocation()
        default:
            break
        }
    }

    func distance(to stop: TrailStop) -> CLLocationDistance? {
        guard let userLocation else { return nil }
        let target = CLLocation(latitude: stop.latitude, longitude: stop.longitude)
        return userLocation.distance(from: target)
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        let allowed = manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways
        if wantsLocation && allowed {
            manager.requestLocation()
            manager.startUpdatingLocation()
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latest = locations.last else { return }
        userLocation = latest
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // The trail remains usable without a location fix.
    }
}

func formattedDistance(_ distance: CLLocationDistance) -> String {
    if distance < 1000 {
        return "\(Int(distance.rounded())) m"
    }
    return String(format: "%.1f km", distance / 1000)
}
