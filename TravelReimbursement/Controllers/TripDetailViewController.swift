//
//  TripDetailViewController.swift
//  TravelReimbursement
//
//  Everything about one recorded trip: the amount owed, the GPS route,
//  when and where it happened, and how the reimbursement was calculated.
//

import UIKit

final class TripDetailViewController: UIViewController {

    // MARK: - Properties

    private let tripID: UUID
    private var trip: Trip? { TripStore.shared.trip(withID: tripID) }

    // MARK: - Views

    private let scrollView = UIScrollView()
    private let contentStack = UIStackView()

    // Header
    private let amountLabel = UILabel()
    private let purposeLabel = UILabel()
    private let statusBadge = StatusBadgeLabel()

    private let mapView = RouteMapView()

    // Trip rows
    private let fromRow = DetailRowView(title: "From")
    private let toRow = DetailRowView(title: "To")
    private let dateRow = DetailRowView(title: "Date")
    private let timeRow = DetailRowView(title: "Time")
    private let durationRow = DetailRowView(title: "Duration")

    private let breakdownView = ReimbursementBreakdownView()
    private let notesLabel = UILabel()

    private let submitButton = Theme.makePrimaryButton(title: "Submit for Reimbursement", systemImage: "paperplane.fill")

    // MARK: - Init

    init(tripID: UUID) {
        self.tripID = tripID
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Trip Details"
        view.backgroundColor = Theme.Colors.background
        navigationItem.largeTitleDisplayMode = .never
        setUpLayout()
        submitButton.addTarget(self, action: #selector(submitTapped), for: .touchUpInside)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Refresh in case the trip was changed on the Edit screen.
        updateValues()
    }

    // MARK: - Layout

    private func setUpLayout() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)

        contentStack.axis = .vertical
        contentStack.spacing = Theme.Spacing.medium
        contentStack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(contentStack)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: Theme.Spacing.medium),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -Theme.Spacing.large),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: Theme.Spacing.medium),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -Theme.Spacing.medium),
            // Content is as wide as the screen, so the page only scrolls vertically.
            contentStack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -2 * Theme.Spacing.medium)
        ])

        contentStack.addArrangedSubview(makeHeaderCard())

        mapView.heightAnchor.constraint(equalToConstant: 200).isActive = true
        contentStack.addArrangedSubview(mapView)

        contentStack.addArrangedSubview(CardView(title: "Trip", rows: [fromRow, toRow, dateRow, timeRow, durationRow]))
        contentStack.addArrangedSubview(CardView(content: breakdownView))

        notesLabel.font = Theme.Fonts.body
        notesLabel.numberOfLines = 0
        contentStack.addArrangedSubview(CardView(title: "Notes", rows: [notesLabel]))
        contentStack.addArrangedSubview(submitButton)
    }

    /// Big amount, trip purpose and status at the top of the screen.
    private func makeHeaderCard() -> UIView {
        amountLabel.font = UIFont.systemFont(ofSize: 40, weight: .bold)
        amountLabel.textColor = Theme.Colors.money
        amountLabel.textAlignment = .center

        purposeLabel.font = Theme.Fonts.title
        purposeLabel.textAlignment = .center
        purposeLabel.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [amountLabel, purposeLabel, statusBadge])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = Theme.Spacing.small
        return CardView(content: stack)
    }

    // MARK: - Data

    private func updateValues() {
        guard let trip = trip else { return }

        amountLabel.text = Formatters.currency(trip.reimbursementAmount)
        purposeLabel.text = trip.purpose
        statusBadge.configure(with: trip.status)

        mapView.showRoute(trip.route.map(\.coordinate), finished: true)

        fromRow.setValue(trip.startLocation)
        toRow.setValue(trip.endLocation)
        dateRow.setValue(Formatters.date(trip.startTime))
        timeRow.setValue("\(Formatters.time(trip.startTime)) – \(Formatters.time(trip.endTime))")
        durationRow.setValue(Formatters.duration(trip.duration))
        breakdownView.configure(with: trip)

        notesLabel.text = trip.notes.isEmpty ? "No notes" : trip.notes
        notesLabel.textColor = trip.notes.isEmpty ? Theme.Colors.secondaryText : Theme.Colors.primaryText

        // Only pending trips can be edited or submitted.
        let isPending = trip.status == .pending
        submitButton.isHidden = !isPending
        navigationItem.rightBarButtonItem = isPending
            ? UIBarButtonItem(barButtonSystemItem: .edit, target: self, action: #selector(editTapped))
            : nil
    }

    // MARK: - Actions

    @objc private func editTapped() {
        guard let trip = trip else { return }
        navigationController?.pushViewController(TripFormViewController(editing: trip), animated: true)
    }

    @objc private func submitTapped() {
        guard var trip = trip else { return }
        trip.status = .submitted
        TripStore.shared.save(trip)
        updateValues()

        let alert = UIAlertController(title: "Submitted",
                                      message: "Your reimbursement request of \(Formatters.currency(trip.reimbursementAmount)) was submitted.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
