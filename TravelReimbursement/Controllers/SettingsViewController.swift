//
//  SettingsViewController.swift
//  TravelReimbursement
//
//  The gas price and vehicle fuel economy used to calculate new trips.
//  Trips already recorded keep the values they were calculated with.
//

import UIKit

final class SettingsViewController: UIViewController {

    private let store = TripStore.shared

    private let gasPriceField = FormFieldView(caption: "Gas price ($ per gallon)", placeholder: "4.89",
                                              keyboardType: .decimalPad)
    private let mpgSlider = UISlider()
    private let mpgValueLabel = UILabel()
    private let exampleLabel = UILabel()
    private let saveButton = Theme.makePrimaryButton(title: "Save Settings", systemImage: "checkmark.circle.fill")

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Settings"
        view.backgroundColor = Theme.Colors.background
        navigationItem.largeTitleDisplayMode = .never

        setUpLayout()
        gasPriceField.text = String(format: "%.2f", store.defaultGasPrice)
        mpgSlider.value = Float(store.defaultVehicleMPG)
        updateLabels()

        gasPriceField.textField.addTarget(self, action: #selector(valuesChanged), for: .editingChanged)
        mpgSlider.addTarget(self, action: #selector(valuesChanged), for: .valueChanged)
        saveButton.addTarget(self, action: #selector(saveTapped), for: .touchUpInside)

        let tap = UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing(_:)))
        tap.cancelsTouchesInView = false
        view.addGestureRecognizer(tap)
    }

    private func setUpLayout() {
        let intro = UILabel()
        intro.text = "Your reimbursement is the gas your car used for the trip, at this gas price:\n(miles ÷ MPG) × gas price"
        intro.font = Theme.Fonts.caption
        intro.textColor = Theme.Colors.secondaryText
        intro.numberOfLines = 0

        // MPG slider with its current value on the right.
        let mpgTitle = UILabel()
        mpgTitle.text = "Vehicle fuel economy"
        mpgTitle.font = Theme.Fonts.caption
        mpgTitle.textColor = Theme.Colors.secondaryText
        mpgValueLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 15, weight: .semibold)
        mpgValueLabel.textAlignment = .right
        let mpgHeader = UIStackView(arrangedSubviews: [mpgTitle, mpgValueLabel])
        mpgHeader.axis = .horizontal

        mpgSlider.minimumValue = 10
        mpgSlider.maximumValue = 60
        mpgSlider.minimumTrackTintColor = Theme.Colors.primary

        let mpgStack = UIStackView(arrangedSubviews: [mpgHeader, mpgSlider])
        mpgStack.axis = .vertical
        mpgStack.spacing = 4

        exampleLabel.font = Theme.Fonts.body
        exampleLabel.textColor = Theme.Colors.money
        exampleLabel.textAlignment = .center
        exampleLabel.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [intro, gasPriceField, mpgStack, exampleLabel, saveButton])
        stack.axis = .vertical
        stack.spacing = Theme.Spacing.large
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: Theme.Spacing.medium),
            stack.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: Theme.Spacing.medium),
            stack.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -Theme.Spacing.medium)
        ])
    }

    private var mpg: Double { Double(mpgSlider.value.rounded()) }

    @objc private func valuesChanged() {
        updateLabels()
    }

    private func updateLabels() {
        mpgValueLabel.text = "\(Int(mpg)) MPG"
        let gasPrice = Double(gasPriceField.text) ?? 0
        let tenMiles = Trip.reimbursement(miles: 10, mpg: mpg, gasPrice: gasPrice)
        exampleLabel.text = "A 10-mile trip pays back \(Formatters.currency(tenMiles))"
    }

    @objc private func saveTapped() {
        guard let gasPrice = Double(gasPriceField.text), gasPrice > 0 else {
            let alert = UIAlertController(title: "Check the gas price",
                                          message: "Enter the price per gallon, for example 4.89.",
                                          preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }
        store.defaultGasPrice = gasPrice
        store.defaultVehicleMPG = mpg
        navigationController?.popViewController(animated: true)
    }
}
