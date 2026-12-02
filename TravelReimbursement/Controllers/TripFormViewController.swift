//
//  TripFormViewController.swift
//  TravelReimbursement
//
//  Shown right after the employee taps "Stop Trip": shows the GPS distance
//  and route, asks what the trip was for, and calculates how much the
//  company pays back. The same screen edits the purpose and notes of a
//  saved trip. The distance itself comes from GPS and cannot be typed in.
//

import UIKit
import CoreLocation

final class TripFormViewController: UIViewController {

    // MARK: - Properties

    private var trip: Trip
    /// true right after a trip was recorded; false when editing a saved trip.
    private let isNewTrip: Bool
    private let geocoder = CLGeocoder()

    // MARK: - Views

    private let scrollView = UIScrollView()
    private let formStack = UIStackView()

    private let distanceLabel = UILabel()
    private let timeLabel = UILabel()
    private let fromRow = DetailRowView(title: "From")
    private let toRow = DetailRowView(title: "To")
    private let mapView = RouteMapView()

    private let purposeField = FormFieldView(caption: "What was this trip for?",
                                             placeholder: "e.g. Client meeting in Irvine")
    private let notesTextView = UITextView()
    private let breakdownView = ReimbursementBreakdownView()
    private let saveButton: UIButton

    // MARK: - Init

    /// For a trip that was just recorded.
    init(newTrip: Trip) {
        trip = newTrip
        isNewTrip = true
        saveButton = Theme.makePrimaryButton(title: "Save Trip", systemImage: "checkmark.circle.fill")
        super.init(nibName: nil, bundle: nil)
    }

    /// For changing the purpose or notes of a saved trip.
    init(editing trip: Trip) {
        self.trip = trip
        isNewTrip = false
        saveButton = Theme.makePrimaryButton(title: "Save Changes", systemImage: "checkmark.circle.fill")
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = isNewTrip ? "Trip Complete" : "Edit Trip"
        view.backgroundColor = Theme.Colors.background
        navigationItem.largeTitleDisplayMode = .never

        if isNewTrip {
            // Leaving without saving would lose the recorded trip, so ask first.
            navigationItem.hidesBackButton = true
            navigationItem.leftBarButtonItem = UIBarButtonItem(title: "Discard", style: .plain,
                                                               target: self, action: #selector(discardTapped))
        }
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .save,
                                                            target: self, action: #selector(saveTapped))

        setUpScrollView()
        setUpForm()
        fillInValues()
        lookUpAddresses()

        saveButton.addTarget(self, action: #selector(saveTapped), for: .touchUpInside)
        let tap = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing(_:)))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if isNewTrip {
            navigationController?.interactivePopGestureRecognizer?.isEnabled = false
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // Ask for the purpose straight away.
        if isNewTrip && purposeField.text.isEmpty {
            purposeField.textField.becomeFirstResponder()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        navigationController?.interactivePopGestureRecognizer?.isEnabled = true
    }

    // MARK: - Layout

    private func setUpScrollView() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.keyboardDismissMode = .interactive
        view.addSubview(scrollView)

        formStack.axis = .vertical
        formStack.spacing = Theme.Spacing.medium
        formStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(formStack)

        NSLayoutConstraint.activate([
            // Scroll view fills the safe area and stops above the keyboard.
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),

            formStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: Theme.Spacing.medium),
            formStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -Theme.Spacing.large),
            formStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: Theme.Spacing.medium),
            formStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -Theme.Spacing.medium),
            // Content is as wide as the screen, so the page only scrolls vertically.
            formStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -2 * Theme.Spacing.medium)
        ])
    }

    private func setUpForm() {
        // Summary of the recorded drive.
        let caption = UILabel()
        caption.text = "You drove"
        caption.font = Theme.Fonts.caption
        caption.textColor = Theme.Colors.secondaryText
        caption.textAlignment = .center

        distanceLabel.font = UIFont.systemFont(ofSize: 40, weight: .bold)
        distanceLabel.textAlignment = .center
        timeLabel.font = Theme.Fonts.caption
        timeLabel.textColor = Theme.Colors.secondaryText
        timeLabel.textAlignment = .center
        timeLabel.numberOfLines = 0

        let summaryStack = UIStackView(arrangedSubviews: [caption, distanceLabel, timeLabel, CardView.makeDivider(), fromRow, toRow])
        summaryStack.axis = .vertical
        summaryStack.spacing = 6
        formStack.addArrangedSubview(CardView(content: summaryStack))

        // Route map.
        mapView.heightAnchor.constraint(equalToConstant: 180).isActive = true
        formStack.addArrangedSubview(mapView)

        // Purpose and notes.
        formStack.addArrangedSubview(purposeField)

        let notesCaption = UILabel()
        notesCaption.text = "Notes (optional)"
        notesCaption.font = Theme.Fonts.caption
        notesCaption.textColor = Theme.Colors.secondaryText
        notesTextView.font = Theme.Fonts.body
        notesTextView.backgroundColor = Theme.Colors.card
        notesTextView.layer.cornerRadius = 8
        notesTextView.layer.borderWidth = 0.5
        notesTextView.layer.borderColor = UIColor.separator.cgColor
        notesTextView.heightAnchor.constraint(equalToConstant: 80).isActive = true
        let notesStack = UIStackView(arrangedSubviews: [notesCaption, notesTextView])
        notesStack.axis = .vertical
        notesStack.spacing = 4
        formStack.addArrangedSubview(notesStack)

        // How much the company pays back.
        formStack.addArrangedSubview(CardView(content: breakdownView))
        formStack.addArrangedSubview(saveButton)
    }

    // MARK: - Data

    private func fillInValues() {
        distanceLabel.text = Formatters.miles(trip.distanceMiles, digits: 2)
        timeLabel.text = "\(Formatters.date(trip.startTime)) • \(Formatters.time(trip.startTime)) – "
            + "\(Formatters.time(trip.endTime)) (\(Formatters.duration(trip.duration)))"
        fromRow.setValue(trip.startLocation.isEmpty ? "Finding address…" : trip.startLocation)
        toRow.setValue(trip.endLocation.isEmpty ? "Finding address…" : trip.endLocation)
        mapView.showRoute(trip.route.map(\.coordinate), finished: true)
        purposeField.text = trip.purpose
        notesTextView.text = trip.notes
        breakdownView.configure(with: trip)
    }

    /// Turns the first and last GPS points into street addresses.
    private func lookUpAddresses() {
        guard trip.startLocation.isEmpty || trip.endLocation.isEmpty,
              let first = trip.route.first, let last = trip.route.last else { return }

        // CLGeocoder handles one request at a time, so look up the end after the start.
        lookUpAddress(of: first) { [weak self] start in
            guard let self = self else { return }
            self.trip.startLocation = start
            self.fromRow.setValue(start)
            self.lookUpAddress(of: last) { [weak self] end in
                self?.trip.endLocation = end
                self?.toRow.setValue(end)
            }
        }
    }

    private func lookUpAddress(of point: RoutePoint, completion: @escaping (String) -> Void) {
        let location = CLLocation(latitude: point.latitude, longitude: point.longitude)
        geocoder.reverseGeocodeLocation(location) { placemarks, _ in
            let address = placemarks?.first.map(Self.describe) ?? Self.coordinateText(point)
            DispatchQueue.main.async { completion(address) }
        }
    }

    /// "1234 Main St, Irvine"
    private static func describe(_ placemark: CLPlacemark) -> String {
        let street = [placemark.subThoroughfare, placemark.thoroughfare].compactMap { $0 }.joined(separator: " ")
        let parts = [street.isEmpty ? placemark.name : street, placemark.locality]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
        return parts.isEmpty ? "Unknown location" : parts.joined(separator: ", ")
    }

    /// Used when there is no address, e.g. no internet connection.
    private static func coordinateText(_ point: RoutePoint) -> String {
        String(format: "%.4f, %.4f", point.latitude, point.longitude)
    }

    // MARK: - Actions

    @objc private func saveTapped() {
        let purpose = purposeField.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !purpose.isEmpty else {
            let alert = UIAlertController(title: "What was this trip for?",
                                          message: "Enter the purpose of the trip so your company can approve it.",
                                          preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default) { [weak self] _ in
                self?.purposeField.textField.becomeFirstResponder()
            })
            present(alert, animated: true)
            return
        }

        trip.purpose = purpose
        trip.notes = notesTextView.text.trimmingCharacters(in: .whitespacesAndNewlines)
        // If the address lookup hasn't finished, save the coordinates instead.
        if trip.startLocation.isEmpty, let first = trip.route.first {
            trip.startLocation = Self.coordinateText(first)
        }
        if trip.endLocation.isEmpty, let last = trip.route.last {
            trip.endLocation = Self.coordinateText(last)
        }
        geocoder.cancelGeocode()
        TripStore.shared.save(trip)

        guard let navigationController = navigationController else { return }
        if isNewTrip {
            // Go to the saved trip's details, with Home underneath it.
            let home = navigationController.viewControllers.first ?? HomeViewController()
            navigationController.setViewControllers([home, TripDetailViewController(tripID: trip.id)], animated: true)
        } else {
            navigationController.popViewController(animated: true)
        }
    }

    @objc private func discardTapped() {
        let alert = UIAlertController(title: "Discard this trip?",
                                      message: "The \(Formatters.miles(trip.distanceMiles)) you drove will not be saved.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Keep", style: .cancel))
        alert.addAction(UIAlertAction(title: "Discard", style: .destructive) { [weak self] _ in
            self?.geocoder.cancelGeocode()
            self?.navigationController?.popViewController(animated: true)
        })
        present(alert, animated: true)
    }
}
