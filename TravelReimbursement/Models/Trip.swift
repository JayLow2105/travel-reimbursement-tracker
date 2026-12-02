//
//  Trip.swift
//  TravelReimbursement
//
//  One business trip an employee drove and wants to be paid back for.
//  The distance and route come from GPS while the trip is being recorded.
//

import Foundation
import CoreLocation

enum TripStatus: String, CaseIterable, Codable {
    case pending = "Pending"
    case submitted = "Submitted"
    case paid = "Paid"
}

/// One GPS point on a trip's route. CLLocationCoordinate2D is not Codable,
/// so the route is saved with this small type instead.
struct RoutePoint: Codable {
    let latitude: Double
    let longitude: Double

    init(_ coordinate: CLLocationCoordinate2D) {
        latitude = coordinate.latitude
        longitude = coordinate.longitude
    }

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

struct Trip: Codable {
    let id: UUID
    /// What the trip was for. The employee enters it after pressing Stop.
    var purpose: String
    var notes: String
    /// Addresses of where the trip started and ended (looked up from GPS).
    var startLocation: String
    var endLocation: String
    var startTime: Date
    var endTime: Date
    /// Distance driven in miles, measured by GPS.
    var distanceMiles: Double
    /// Gas price in dollars per gallon at the time of the trip.
    var gasPricePerGallon: Double
    /// Fuel economy of the employee's vehicle, in miles per gallon.
    var vehicleMPG: Double
    /// GPS points recorded during the trip, used to draw the route map.
    var route: [RoutePoint]
    var status: TripStatus

    init(id: UUID = UUID(),
         purpose: String = "",
         notes: String = "",
         startLocation: String,
         endLocation: String,
         startTime: Date,
         endTime: Date,
         distanceMiles: Double,
         gasPricePerGallon: Double,
         vehicleMPG: Double,
         route: [RoutePoint] = [],
         status: TripStatus = .pending) {
        self.id = id
        self.purpose = purpose
        self.notes = notes
        self.startLocation = startLocation
        self.endLocation = endLocation
        self.startTime = startTime
        self.endTime = endTime
        self.distanceMiles = distanceMiles
        self.gasPricePerGallon = gasPricePerGallon
        self.vehicleMPG = vehicleMPG
        self.route = route
        self.status = status
    }

    /// The day the trip happened.
    var date: Date { startTime }

    /// How long the trip took, in seconds.
    var duration: TimeInterval { endTime.timeIntervalSince(startTime) }

    /// Gallons of gas used for the trip.
    var gallonsUsed: Double {
        guard vehicleMPG > 0 else { return 0 }
        return distanceMiles / vehicleMPG
    }

    /// Amount the company pays back: gallons used x gas price.
    var reimbursementAmount: Double {
        Trip.reimbursement(miles: distanceMiles, mpg: vehicleMPG, gasPrice: gasPricePerGallon)
    }

    /// Shared formula so the tracking screen can show a live estimate.
    static func reimbursement(miles: Double, mpg: Double, gasPrice: Double) -> Double {
        guard mpg > 0 else { return 0 }
        return (miles / mpg) * gasPrice
    }
}
