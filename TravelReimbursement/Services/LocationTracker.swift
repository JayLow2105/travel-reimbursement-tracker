//
//  LocationTracker.swift
//  TravelReimbursement
//
//  Records the phone's GPS position while a trip is running and adds up
//  the distance driven. It keeps recording when the app is in the
//  background or the screen is locked (blue location pill in the status bar).
//

import CoreLocation

protocol LocationTrackerDelegate: AnyObject {
    /// Called whenever a new GPS point was added to the trip.
    func trackerDidUpdate(_ tracker: LocationTracker)
    /// Called when tracking cannot work, e.g. location permission was denied.
    func tracker(_ tracker: LocationTracker, didFailWithMessage message: String)
}

final class LocationTracker: NSObject {

    weak var delegate: LocationTrackerDelegate?

    private let manager = CLLocationManager()
    #if DEBUG
    private var demoDrive: DemoDrive?
    #endif

    private(set) var isTracking = false
    private(set) var startTime: Date?
    /// GPS points accepted for this trip, in order.
    private(set) var locations: [CLLocation] = []
    private(set) var distanceMeters: CLLocationDistance = 0

    var distanceMiles: Double { distanceMeters / 1609.344 }

    /// true while playing a pretend drive instead of using real GPS.
    private(set) var isDemo = false
    /// true once a demo drive has reached its destination.
    private(set) var demoArrived = false

    /// Time since the trip started. A demo drive runs faster than real time.
    var elapsedTime: TimeInterval {
        guard let startTime = startTime else { return 0 }
        if isDemo, let last = locations.last {
            // The demo clock follows its pretend GPS timestamps.
            return demoArrived ? last.timestamp.timeIntervalSince(startTime)
                               : Date().timeIntervalSince(startTime) * demoSpeedUp
        }
        return Date().timeIntervalSince(startTime)
    }

    /// When the trip ended (or "now" while it is still running).
    var endTime: Date {
        (startTime ?? Date()).addingTimeInterval(elapsedTime)
    }

    /// Readings less precise than this (in meters) are ignored.
    private let worstAcceptedAccuracy: CLLocationAccuracy = 50
    /// Faster than this (about 200 mph) is a GPS glitch, not driving.
    private let maxPlausibleSpeed: CLLocationSpeed = 90

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.distanceFilter = 10
        manager.activityType = .automotiveNavigation
        manager.pausesLocationUpdatesAutomatically = false
    }

    // MARK: - Start / Stop

    func start() {
        resetTrip()

        switch manager.authorizationStatus {
        case .notDetermined:
            // Updates start in locationManagerDidChangeAuthorization once the user answers.
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways:
            beginUpdates()
        default:
            reportPermissionDenied()
        }
    }

    func stop() {
        isTracking = false
        stopDemo()
        manager.stopUpdatingLocation()
        if Self.canRecordInBackground {
            manager.allowsBackgroundLocationUpdates = false
        }
    }

    private func resetTrip() {
        locations = []
        distanceMeters = 0
        startTime = Date()
        isTracking = true
        isDemo = false
        demoArrived = false
    }

    /// Feeds GPS readings into the trip and tells the delegate if any were added.
    private func handle(_ newLocations: [CLLocation]) {
        guard isTracking else { return }
        var changed = false
        for location in newLocations where add(location) {
            changed = true
        }
        if changed {
            delegate?.trackerDidUpdate(self)
        }
    }

    // MARK: - Helpers

    /// Background recording needs the "location" background mode in Info.plist;
    /// turning it on without that would crash, so check first.
    private static var canRecordInBackground: Bool {
        let modes = Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String] ?? []
        return modes.contains("location")
    }

    private func beginUpdates() {
        if Self.canRecordInBackground {
            manager.allowsBackgroundLocationUpdates = true
            manager.showsBackgroundLocationIndicator = true
        }
        manager.startUpdatingLocation()
    }

    private func reportPermissionDenied() {
        isTracking = false
        delegate?.tracker(self, didFailWithMessage:
            "Mileage Pay needs your location to measure the trip. Turn on Location in Settings > Mileage Pay.")
    }

    /// Adds a GPS reading to the trip if it is precise and actually moved.
    private func add(_ location: CLLocation) -> Bool {
        guard let startTime = startTime,
              location.timestamp >= startTime,  // skip old cached positions
              location.horizontalAccuracy >= 0,
              location.horizontalAccuracy <= worstAcceptedAccuracy else {
            return false
        }

        guard let last = locations.last else {
            locations.append(location)
            return true
        }

        let step = location.distance(from: last)
        // While parked, GPS drifts a few meters. Count movement only once it
        // is bigger than the reading's margin of error.
        guard step >= location.horizontalAccuracy else { return false }

        let seconds = location.timestamp.timeIntervalSince(last.timestamp)
        if seconds > 0 && step / seconds > maxPlausibleSpeed { return false }

        distanceMeters += step
        locations.append(location)
        return true
    }
}

// MARK: - CLLocationManagerDelegate

extension LocationTracker: CLLocationManagerDelegate {

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard isTracking else { return }
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            beginUpdates()
        case .denied, .restricted:
            manager.stopUpdatingLocation()
            reportPermissionDenied()
        default:
            break
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations newLocations: [CLLocation]) {
        guard !isDemo else { return }
        handle(newLocations)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // "Location unknown" is temporary (e.g. in a tunnel); the manager keeps trying.
        if let clError = error as? CLError, clError.code == .denied {
            manager.stopUpdatingLocation()
            reportPermissionDenied()
        }
    }
}

// MARK: - Demo drive (DEBUG builds only)

extension LocationTracker {

    #if DEBUG
    /// Starts a pretend drive instead of real GPS, for presenting the app.
    func startDemo() {
        resetTrip()
        isDemo = true
        let drive = DemoDrive(startTime: startTime ?? Date())
        drive.onLocation = { [weak self] location in
            self?.handle([location])
        }
        drive.onArrival = { [weak self] in
            guard let self = self else { return }
            self.demoArrived = true
            self.delegate?.trackerDidUpdate(self)
        }
        demoDrive = drive
        drive.start()
    }

    private func stopDemo() {
        demoDrive?.stop()
        demoDrive = nil
    }

    fileprivate var demoSpeedUp: Double { DemoDrive.speedUp }
    #else
    private func stopDemo() {}
    fileprivate var demoSpeedUp: Double { 1 }
    #endif
}
