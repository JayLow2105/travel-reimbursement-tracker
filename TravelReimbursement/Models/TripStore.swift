//
//  TripStore.swift
//  TravelReimbursement
//
//  Keeps the employee's trips and saves them to a JSON file on the phone,
//  so recorded trips are still there after the app is closed.
//  The gas price and vehicle MPG settings are kept in UserDefaults.
//

import Foundation

final class TripStore {

    static let shared = TripStore()

    private(set) var trips: [Trip] = []

    private let fileURL: URL = FileManager.default
        .urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("trips.json")

    private init() {
        load()
    }

    // MARK: - Settings used to calculate new trips

    private enum Keys {
        static let gasPrice = "defaultGasPrice"
        static let vehicleMPG = "defaultVehicleMPG"
    }

    /// Gas price in dollars per gallon applied to new trips.
    var defaultGasPrice: Double {
        get { UserDefaults.standard.object(forKey: Keys.gasPrice) as? Double ?? 4.89 }
        set { UserDefaults.standard.set(newValue, forKey: Keys.gasPrice) }
    }

    /// The employee's vehicle fuel economy applied to new trips.
    var defaultVehicleMPG: Double {
        get { UserDefaults.standard.object(forKey: Keys.vehicleMPG) as? Double ?? 28 }
        set { UserDefaults.standard.set(newValue, forKey: Keys.vehicleMPG) }
    }

    // MARK: - Summary values for the Home screen

    var totalMiles: Double {
        trips.reduce(0) { $0 + $1.distanceMiles }
    }

    var totalReimbursement: Double {
        trips.reduce(0) { $0 + $1.reimbursementAmount }
    }

    var amountOwed: Double {
        trips.filter { $0.status != .paid }.reduce(0) { $0 + $1.reimbursementAmount }
    }

    // MARK: - Reading and changing trips

    func trips(with status: TripStatus?) -> [Trip] {
        guard let status = status else { return trips }
        return trips.filter { $0.status == status }
    }

    func trip(withID id: UUID) -> Trip? {
        trips.first { $0.id == id }
    }

    /// Adds a new trip, or replaces the existing trip that has the same id.
    func save(_ trip: Trip) {
        if let index = trips.firstIndex(where: { $0.id == trip.id }) {
            trips[index] = trip
        } else {
            trips.insert(trip, at: 0)
        }
        writeToDisk()
    }

    func delete(tripID: UUID) {
        trips.removeAll { $0.id == tripID }
        writeToDisk()
    }

    // MARK: - Saving to disk

    private func load() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        do {
            trips = try JSONDecoder().decode([Trip].self, from: data)
        } catch {
            print("Could not read saved trips: \(error)")
        }
    }

    private func writeToDisk() {
        do {
            let data = try JSONEncoder().encode(trips)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("Could not save trips: \(error)")
        }
    }
}
