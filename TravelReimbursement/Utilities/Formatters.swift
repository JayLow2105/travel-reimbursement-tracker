//
//  Formatters.swift
//  TravelReimbursement
//
//  Helpers for showing money, miles, dates and times the same way on every screen.
//

import Foundation

enum Formatters {

    private static let currencyFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter
    }()

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        return formatter
    }()

    private static let durationFormatter: DateComponentsFormatter = {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute]
        formatter.unitsStyle = .short
        formatter.zeroFormattingBehavior = .dropLeading
        return formatter
    }()

    /// 12.5 -> "$12.50"
    static func currency(_ value: Double) -> String {
        currencyFormatter.string(from: NSNumber(value: value)) ?? "$0.00"
    }

    /// 42.25 -> "42.3 mi" (or "42.25 mi" with digits: 2)
    static func miles(_ value: Double, digits: Int = 1) -> String {
        "\(number(value, digits: digits)) mi"
    }

    /// 28 -> "28", 27.5 -> "27.5"; always uses exactly `digits` decimals when given.
    static func number(_ value: Double, digits: Int? = nil) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = digits ?? 0
        formatter.maximumFractionDigits = digits ?? 1
        return formatter.string(from: NSNumber(value: value)) ?? "0"
    }

    /// Date -> "Oct 29, 2026"
    static func date(_ value: Date) -> String {
        dateFormatter.string(from: value)
    }

    /// Date -> "3:45 PM"
    static func time(_ value: Date) -> String {
        timeFormatter.string(from: value)
    }

    /// 3900 seconds -> "1 hr, 5 min"; under a minute -> "< 1 min"
    static func duration(_ seconds: TimeInterval) -> String {
        guard seconds >= 60 else { return "< 1 min" }
        return durationFormatter.string(from: seconds) ?? ""
    }

    /// Running clock for the tracking screen: 754 seconds -> "00:12:34"
    static func clock(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        return String(format: "%02d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
    }
}
