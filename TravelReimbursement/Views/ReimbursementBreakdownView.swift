//
//  ReimbursementBreakdownView.swift
//  TravelReimbursement
//
//  Step-by-step reimbursement calculation:
//  distance ÷ MPG = gallons, gallons × gas price = amount paid back.
//

import UIKit

final class ReimbursementBreakdownView: UIStackView {

    private let distanceRow = DetailRowView(title: "Distance (GPS)")
    private let mpgRow = DetailRowView(title: "Vehicle MPG")
    private let gallonsRow = DetailRowView(title: "Gas used")
    private let gasPriceRow = DetailRowView(title: "Gas price")
    private let totalRow = DetailRowView(title: "Reimbursement")

    init() {
        super.init(frame: .zero)
        axis = .vertical
        spacing = 10

        let titleLabel = UILabel()
        titleLabel.text = "Calculation"
        titleLabel.font = Theme.Fonts.title

        for view in [titleLabel, distanceRow, mpgRow, gallonsRow, gasPriceRow, CardView.makeDivider(), totalRow] {
            addArrangedSubview(view)
        }
    }

    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with trip: Trip) {
        distanceRow.setValue(Formatters.miles(trip.distanceMiles, digits: 2))
        mpgRow.setValue("\(Formatters.number(trip.vehicleMPG)) MPG")
        gallonsRow.setValue(String(format: "%.2f gal", trip.gallonsUsed))
        gasPriceRow.setValue("\(Formatters.currency(trip.gasPricePerGallon)) / gal")
        totalRow.setValue(Formatters.currency(trip.reimbursementAmount), color: Theme.Colors.money)
    }
}
