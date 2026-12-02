//
//  TrackingViewController.swift
//  TravelReimbursement
//
//  Shown after the employee taps "Start Trip". GPS records the drive while
//  this screen shows a live map, the miles driven, the time, and the pay so far.
//  Tapping "Stop Trip" ends the recording and moves on to the Finish Trip screen.
//

import UIKit
import MapKit

final class TrackingViewController: UIViewController {

    // MARK: - Properties

    private let tracker = LocationTracker()
    private let store = TripStore.shared
    private var clockTimer: Timer?
    /// true for a pretend drive started with the Demo Drive button (DEBUG builds).
    private let isDemo: Bool
    private var hasZoomedToDemoRoute = false

    // MARK: - Init

    init(demo: Bool = false) {
        isDemo = demo
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Views

    private let mapView = RouteMapView()
    private let statusLabel = UILabel()
    private let distanceLabel = UILabel()
    private let timeValueLabel = UILabel()
    private let payValueLabel = UILabel()
    private let stopButton = Theme.makePrimaryButton(title: "Stop Trip", systemImage: "stop.circle.fill")

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = isDemo ? "Demo Trip" : "Trip in Progress"
        view.backgroundColor = Theme.Colors.background
        navigationItem.largeTitleDisplayMode = .never

        // The trip must be stopped or cancelled on purpose, not by tapping Back.
        navigationItem.hidesBackButton = true
        navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Cancel", style: .plain,
                                                           target: self, action: #selector(cancelTapped))

        setUpLayout()
        stopButton.configuration?.baseBackgroundColor = .systemRed
        stopButton.addTarget(self, action: #selector(stopTapped), for: .touchUpInside)

        tracker.delegate = self
        #if DEBUG
        if isDemo {
            tracker.startDemo()
        } else {
            tracker.start()
        }
        #else
        tracker.start()
        #endif
        startClock()
        updateStats()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.interactivePopGestureRecognizer?.isEnabled = false
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.interactivePopGestureRecognizer?.isEnabled = true
    }

    deinit {
        clockTimer?.invalidate()
    }

    // MARK: - Layout

    private func setUpLayout() {
        // A demo drive is not where the phone is, so follow the route instead of the blue dot.
        if !isDemo {
            mapView.showsUserLocation = true
            mapView.userTrackingMode = .follow
        }
        mapView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(mapView)

        // Status line: "Waiting for GPS..." then "Recording".
        statusLabel.font = UIFont.preferredFont(forTextStyle: .subheadline)
        statusLabel.textAlignment = .center

        // Big live distance.
        distanceLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 56, weight: .bold)
        distanceLabel.textAlignment = .center
        distanceLabel.adjustsFontSizeToFitWidth = true
        let milesCaption = UILabel()
        milesCaption.text = "miles driven"
        milesCaption.font = Theme.Fonts.caption
        milesCaption.textColor = Theme.Colors.secondaryText
        milesCaption.textAlignment = .center

        // Time and estimated pay side by side.
        let statsRow = UIStackView(arrangedSubviews: [
            makeStat(title: "Time", valueLabel: timeValueLabel, color: Theme.Colors.primaryText),
            makeStat(title: "Pay so far", valueLabel: payValueLabel, color: Theme.Colors.money)
        ])
        statsRow.axis = .horizontal
        statsRow.distribution = .fillEqually

        let infoStack = UIStackView(arrangedSubviews: [statusLabel, distanceLabel, milesCaption, statsRow])
        infoStack.axis = .vertical
        infoStack.spacing = 4
        infoStack.setCustomSpacing(Theme.Spacing.medium, after: milesCaption)
        let infoCard = CardView(content: infoStack)
        infoCard.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(infoCard)
        view.addSubview(stopButton)

        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            mapView.topAnchor.constraint(equalTo: guide.topAnchor, constant: Theme.Spacing.small),
            mapView.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: Theme.Spacing.medium),
            mapView.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -Theme.Spacing.medium),

            infoCard.topAnchor.constraint(equalTo: mapView.bottomAnchor, constant: Theme.Spacing.medium),
            infoCard.leadingAnchor.constraint(equalTo: mapView.leadingAnchor),
            infoCard.trailingAnchor.constraint(equalTo: mapView.trailingAnchor),

            stopButton.topAnchor.constraint(equalTo: infoCard.bottomAnchor, constant: Theme.Spacing.medium),
            stopButton.leadingAnchor.constraint(equalTo: mapView.leadingAnchor),
            stopButton.trailingAnchor.constraint(equalTo: mapView.trailingAnchor),
            stopButton.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -Theme.Spacing.medium),
            // The map takes whatever room is left, but never gets tiny.
            mapView.heightAnchor.constraint(greaterThanOrEqualToConstant: 160)
        ])
    }

    private func makeStat(title: String, valueLabel: UILabel, color: UIColor) -> UIStackView {
        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = Theme.Fonts.caption
        titleLabel.textColor = Theme.Colors.secondaryText
        titleLabel.textAlignment = .center

        valueLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 22, weight: .semibold)
        valueLabel.textColor = color
        valueLabel.textAlignment = .center

        let stack = UIStackView(arrangedSubviews: [valueLabel, titleLabel])
        stack.axis = .vertical
        stack.spacing = 2
        return stack
    }

    // MARK: - Live updates

    private func startClock() {
        clockTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.updateStats()
        }
    }

    private func updateStats() {
        let miles = tracker.distanceMiles
        distanceLabel.text = Formatters.number(miles, digits: 2)

        timeValueLabel.text = Formatters.clock(tracker.elapsedTime)

        let pay = Trip.reimbursement(miles: miles, mpg: store.defaultVehicleMPG, gasPrice: store.defaultGasPrice)
        payValueLabel.text = Formatters.currency(pay)

        if isDemo && tracker.demoArrived {
            statusLabel.text = "Arrived at destination. Tap Stop Trip."
            statusLabel.textColor = Theme.Colors.money
        } else if tracker.locations.isEmpty {
            statusLabel.text = isDemo ? "Loading demo route…" : "Waiting for GPS signal…"
            statusLabel.textColor = Theme.Colors.secondaryText
        } else if isDemo {
            statusLabel.text = "● Demo drive (\(Int(DemoSpeed.value))× speed)"
            statusLabel.textColor = .systemRed
        } else {
            statusLabel.text = "● Recording your trip"
            statusLabel.textColor = .systemRed
        }
    }

    // MARK: - Actions

    @objc private func stopTapped() {
        // Less than ~50 feet: nothing worth paying for was recorded yet.
        guard tracker.locations.count >= 2, tracker.distanceMiles >= 0.01 else {
            let alert = UIAlertController(title: "No distance recorded yet",
                                          message: "Your GPS hasn't recorded any driving for this trip.",
                                          preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Keep Tracking", style: .cancel))
            alert.addAction(UIAlertAction(title: "Discard Trip", style: .destructive) { [weak self] _ in
                self?.endTracking()
                self?.navigationController?.popViewController(animated: true)
            })
            present(alert, animated: true)
            return
        }
        finishTrip()
    }

    @objc private func cancelTapped() {
        let alert = UIAlertController(title: "Cancel this trip?",
                                      message: "The miles recorded so far will not be saved.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Keep Tracking", style: .cancel))
        alert.addAction(UIAlertAction(title: "Discard Trip", style: .destructive) { [weak self] _ in
            self?.endTracking()
            self?.navigationController?.popViewController(animated: true)
        })
        present(alert, animated: true)
    }

    private func endTracking() {
        tracker.stop()
        clockTimer?.invalidate()
        clockTimer = nil
    }

    /// Stops GPS and hands the recorded trip to the Finish Trip screen,
    /// which asks for the purpose and shows the reimbursement.
    private func finishTrip() {
        endTracking()

        let trip = Trip(startLocation: "",
                        endLocation: "",
                        startTime: tracker.startTime ?? Date(),
                        endTime: tracker.endTime,
                        distanceMiles: tracker.distanceMiles,
                        gasPricePerGallon: store.defaultGasPrice,
                        vehicleMPG: store.defaultVehicleMPG,
                        route: tracker.locations.map { RoutePoint($0.coordinate) })

        // Replace this screen so Back can't return to a stopped trip.
        guard let navigationController = navigationController else { return }
        var screens = navigationController.viewControllers
        screens.removeLast()
        screens.append(TripFormViewController(newTrip: trip))
        navigationController.setViewControllers(screens, animated: true)
    }
}

// MARK: - LocationTrackerDelegate

extension TrackingViewController: LocationTrackerDelegate {

    func trackerDidUpdate(_ tracker: LocationTracker) {
        mapView.showRoute(tracker.locations.map(\.coordinate), finished: false)
        if isDemo, let car = tracker.locations.last?.coordinate {
            // Zoom in once, then keep the newest point in the middle.
            if hasZoomedToDemoRoute {
                mapView.setCenter(car, animated: true)
            } else {
                mapView.setRegion(MKCoordinateRegion(center: car, latitudinalMeters: 3000, longitudinalMeters: 3000),
                                  animated: false)
                hasZoomedToDemoRoute = true
            }
        }
        updateStats()
    }

    func tracker(_ tracker: LocationTracker, didFailWithMessage message: String) {
        endTracking()
        let alert = UIAlertController(title: "Location is off", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Open Settings", style: .default) { [weak self] _ in
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
            self?.navigationController?.popViewController(animated: true)
        })
        alert.addAction(UIAlertAction(title: "OK", style: .cancel) { [weak self] _ in
            self?.navigationController?.popViewController(animated: true)
        })
        present(alert, animated: true)
    }
}

/// Speed-up shown on the demo status line (1 in release builds, where there is no demo).
private enum DemoSpeed {
    #if DEBUG
    static let value = DemoDrive.speedUp
    #else
    static let value = 1.0
    #endif
}
