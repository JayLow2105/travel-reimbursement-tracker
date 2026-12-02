//
//  DemoDrive.swift
//  TravelReimbursement
//
//  DEBUG builds only: plays a pretend drive so the app can be shown without
//  actually driving. It asks Apple Maps for a real driving route, then sends
//  GPS points along it to LocationTracker, the same way the phone's GPS would.
//  The drive runs 10x faster than real time so the miles add up quickly.
//

#if DEBUG
import MapKit

final class DemoDrive {

    /// How much faster than real time the demo runs.
    static let speedUp: Double = 10
    /// Pretend driving speed: 25 m/s is about 56 mph.
    private let metersPerSecond: Double = 25
    /// Real seconds between GPS points.
    private let tickInterval: TimeInterval = 0.5

    /// Fountain Valley (Brookhurst St) to Irvine Spectrum Center, about 12 miles.
    private let startPoint = CLLocationCoordinate2D(latitude: 33.7095, longitude: -117.9545)
    private let destination = CLLocationCoordinate2D(latitude: 33.6496, longitude: -117.7434)

    /// Called with each new pretend GPS reading.
    var onLocation: ((CLLocation) -> Void)?
    /// Called once the destination is reached.
    var onArrival: (() -> Void)?

    private let startTime: Date
    private var timer: Timer?
    private var directions: MKDirections?

    private var path: [CLLocationCoordinate2D] = []
    /// Distance from the start of the path to each point on it, in meters.
    private var distanceAlongPath: [CLLocationDistance] = []
    private var metersDriven: CLLocationDistance = 0

    init(startTime: Date) {
        self.startTime = startTime
    }

    // MARK: - Start / Stop

    func start() {
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: MKPlacemark(coordinate: startPoint))
        request.destination = MKMapItem(placemark: MKPlacemark(coordinate: destination))
        request.transportType = .automobile

        let directions = MKDirections(request: request)
        self.directions = directions
        directions.calculate { [weak self] response, _ in
            guard let self = self else { return }
            if let line = response?.routes.first?.polyline, line.pointCount > 1 {
                self.drive(along: Self.coordinates(of: line))
            } else {
                // No internet: drive a rough straight-line route instead.
                self.drive(along: [self.startPoint,
                                   CLLocationCoordinate2D(latitude: 33.6950, longitude: -117.8900),
                                   CLLocationCoordinate2D(latitude: 33.6700, longitude: -117.8200),
                                   self.destination])
            }
        }
    }

    func stop() {
        directions?.cancel()
        timer?.invalidate()
        timer = nil
    }

    // MARK: - Driving

    private func drive(along coordinates: [CLLocationCoordinate2D]) {
        path = coordinates
        distanceAlongPath = [0]
        for i in 1..<coordinates.count {
            let step = CLLocation(latitude: coordinates[i - 1].latitude, longitude: coordinates[i - 1].longitude)
                .distance(from: CLLocation(latitude: coordinates[i].latitude, longitude: coordinates[i].longitude))
            distanceAlongPath.append(distanceAlongPath[i - 1] + step)
        }

        sendLocation()
        timer = Timer.scheduledTimer(withTimeInterval: tickInterval, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    private func tick() {
        let total = distanceAlongPath.last ?? 0
        metersDriven = min(metersDriven + metersPerSecond * tickInterval * Self.speedUp, total)
        sendLocation()
        if metersDriven >= total {
            stop()
            onArrival?()
        }
    }

    private func sendLocation() {
        // Timestamps run 10x fast too, so the speed looks like normal driving.
        let pretendTime = startTime.addingTimeInterval(Date().timeIntervalSince(startTime) * Self.speedUp)
        let location = CLLocation(coordinate: coordinate(atDistance: metersDriven),
                                  altitude: 0,
                                  horizontalAccuracy: 5,
                                  verticalAccuracy: 5,
                                  course: -1,
                                  speed: metersPerSecond,
                                  timestamp: pretendTime)
        onLocation?(location)
    }

    /// The point `distance` meters along the path.
    private func coordinate(atDistance distance: CLLocationDistance) -> CLLocationCoordinate2D {
        guard let next = distanceAlongPath.firstIndex(where: { $0 >= distance }), next > 0 else {
            return path.first ?? startPoint
        }
        let a = path[next - 1], b = path[next]
        let segment = distanceAlongPath[next] - distanceAlongPath[next - 1]
        let fraction = segment > 0 ? (distance - distanceAlongPath[next - 1]) / segment : 0
        return CLLocationCoordinate2D(latitude: a.latitude + (b.latitude - a.latitude) * fraction,
                                      longitude: a.longitude + (b.longitude - a.longitude) * fraction)
    }

    private static func coordinates(of line: MKPolyline) -> [CLLocationCoordinate2D] {
        var coordinates = [CLLocationCoordinate2D](repeating: kCLLocationCoordinate2DInvalid, count: line.pointCount)
        line.getCoordinates(&coordinates, range: NSRange(location: 0, length: line.pointCount))
        return coordinates
    }
}
#endif
