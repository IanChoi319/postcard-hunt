import SwiftUI
import MapKit

struct TrailMapView: View {
    let trail: Trail
    var interactive: Bool = true

    @EnvironmentObject private var store: TrailStore
    @EnvironmentObject private var location: LocationManager
    @State private var position: MapCameraPosition

    init(trail: Trail, interactive: Bool = true, region: MKCoordinateRegion? = nil) {
        self.trail = trail
        self.interactive = interactive
        _position = State(initialValue: .region(region ?? trail.region))
    }

    var body: some View {
        Map(position: $position, interactionModes: interactive ? .all : []) {
            MapPolyline(coordinates: trail.stops.map { displayCoordinate(for: $0) })
                .stroke(
                    Palette.orange.opacity(0.9),
                    style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round, dash: [1.5, 9])
                )

            ForEach(trail.stops) { stop in
                Annotation(stop.name, coordinate: displayCoordinate(for: stop), anchor: .center) {
                    StopMapPin(number: stop.number, completed: store.isCompleted(stop))
                }
            }

            UserAnnotation()
        }
        .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll))
    }

    /// Some stops sit only a few dozen metres apart. Nudge only their map
    /// pins so all the numbers stay readable; directions and distances still
    /// use the true `TrailStop` coordinates.
    private func displayCoordinate(for stop: TrailStop) -> CLLocationCoordinate2D {
        switch stop.id {
        case "peihomarket":
            return CLLocationCoordinate2D(latitude: stop.latitude + 0.00065, longitude: stop.longitude - 0.00055)
        case "yuchau":
            return CLLocationCoordinate2D(latitude: stop.latitude + 0.00010, longitude: stop.longitude + 0.00080)
        case "tainan":
            return CLLocationCoordinate2D(latitude: stop.latitude - 0.00040, longitude: stop.longitude - 0.00050)
        // Yau Ma Tei & Jordan: Tin Hau / Mido / Jade and Temple / Shanghai sit very close.
        case "ymt-tinhau":
            return CLLocationCoordinate2D(latitude: stop.latitude + 0.00045, longitude: stop.longitude + 0.00035)
        case "ymt-mido":
            return CLLocationCoordinate2D(latitude: stop.latitude - 0.00030, longitude: stop.longitude - 0.00025)
        case "ymt-templestreet":
            return CLLocationCoordinate2D(latitude: stop.latitude - 0.00045, longitude: stop.longitude)
        case "ymt-shanghai":
            return CLLocationCoordinate2D(latitude: stop.latitude + 0.00045, longitude: stop.longitude - 0.00020)
        case "ymt-jade":
            return CLLocationCoordinate2D(latitude: stop.latitude - 0.00045, longitude: stop.longitude + 0.00060)
        // Kowloon City: Hau Wong / Stone Houses and Market / Little Thailand overlap.
        case "kcc-hauwong":
            return CLLocationCoordinate2D(latitude: stop.latitude - 0.00025, longitude: stop.longitude + 0.00035)
        case "kcc-stonehouses":
            return CLLocationCoordinate2D(latitude: stop.latitude + 0.00020, longitude: stop.longitude - 0.00025)
        case "kcc-market":
            return CLLocationCoordinate2D(latitude: stop.latitude + 0.00045, longitude: stop.longitude - 0.00045)
        case "kcc-littlethailand":
            return CLLocationCoordinate2D(latitude: stop.latitude - 0.00035, longitude: stop.longitude + 0.00045)
        default:
            return stop.coordinate
        }
    }
}

struct StopMapPin: View {
    let number: Int
    let completed: Bool

    var body: some View {
        Text("\(number)")
            .font(.system(size: 13, weight: .heavy, design: .rounded))
            .foregroundStyle(Palette.paperLight)
            .frame(width: 30, height: 30)
            .background(Circle().fill(completed ? Palette.teal : Palette.orange))
            .overlay(Circle().stroke(Palette.paperLight, lineWidth: 2.5))
            .shadow(color: Palette.ink.opacity(0.28), radius: 3, x: 0, y: 2)
            .accessibilityLabel(completed ? "Stop \(number), collected" : "Stop \(number)")
    }
}
