//
//  CardView.swift
//  TravelReimbursement
//
//  Rounded card with padding, optionally with a title above its rows.
//  Used on the Tracking, Finish Trip and Trip Detail screens.
//

import UIKit

final class CardView: UIView {

    /// A card around any content view.
    init(content: UIView) {
        super.init(frame: .zero)
        backgroundColor = Theme.Colors.card
        layer.cornerRadius = Theme.cornerRadius

        content.translatesAutoresizingMaskIntoConstraints = false
        addSubview(content)
        NSLayoutConstraint.activate([
            content.topAnchor.constraint(equalTo: topAnchor, constant: Theme.Spacing.medium),
            content.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -Theme.Spacing.medium),
            content.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Theme.Spacing.medium),
            content.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Theme.Spacing.medium)
        ])
    }

    /// A card with a headline title and a vertical list of rows.
    convenience init(title: String, rows: [UIView]) {
        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = Theme.Fonts.title

        let stack = UIStackView(arrangedSubviews: [titleLabel] + rows)
        stack.axis = .vertical
        stack.spacing = 10
        self.init(content: stack)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Thin line used to separate rows inside a card.
    static func makeDivider() -> UIView {
        let line = UIView()
        line.backgroundColor = .separator
        line.heightAnchor.constraint(equalToConstant: 1).isActive = true
        return line
    }
}
