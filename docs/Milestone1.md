# CPSC 411 Final Project — Milestone 1: UIKit User Interface

## Application Name

**Mileage Pay** (repository: `travel-reimbursement-tracker`)

## Project Description

Mileage Pay pays employees back for the gas they use when they drive their own car for work. Before leaving, the employee opens the app and taps **Start Trip**. While they drive, the app uses the phone's GPS (Core Location) to record the route and add up the miles, even when the phone is locked. When they arrive they tap **Stop Trip**. The app then asks what the trip was for and calculates how much the company owes them: `(miles ÷ vehicle MPG) × gas price per gallon`. Employees can see each trip's route on a map, check how much they are still owed, and submit trips for reimbursement. This replaces paper mileage logs and guesswork, so employees are paid back fairly and accurately for company driving.

## Implementation Approach

All screens are built **programmatically with UIKit** (Option B). There is no storyboard; the window and `UINavigationController` are created in `SceneDelegate`. Every screen uses **Auto Layout** with anchors and the safe area, and **UIStackView** is used to arrange forms, rows, and cards. `LocationTracker` wraps `CLLocationManager`: it filters out imprecise GPS readings and parked-car drift, then adds up the distance between points. Routes are drawn with **MapKit**. Trips are saved to a JSON file on the phone (`TripStore`), and the gas price and MPG settings are kept in `UserDefaults`.

## Screen List

| # | Screen | Purpose |
|---|--------|---------|
| 1 | `HomeViewController` | Entry point. A large **Start Trip** button, then a summary: amount still owed, number of trips, total miles, and total reimbursement. Links to My Trips and Settings. |
| 2 | `TrackingViewController` | Trip in progress. A live map of the route, the miles driven, the elapsed time, and the pay so far. **Stop Trip** ends the recording; **Cancel** discards it. |
| 3 | `TripFormViewController` | Shown after Stop. Shows the distance, time, start/end addresses and route. Asks **"What was this trip for?"** (required), takes optional notes, and shows the reimbursement calculation. Also used to edit the purpose and notes of a pending trip. |
| 4 | `TripDetailViewController` | One saved trip: amount, purpose, status, route map, times, the step-by-step calculation, and notes. **Submit for Reimbursement** marks a pending trip as submitted. |
| 5 | `TripListViewController` | `UITableView` of all trips with a custom cell. A segmented control filters by status (All / Pending / Submitted / Paid). Swipe to delete a pending trip. |
| 6 | `SettingsViewController` | Gas price per gallon and vehicle MPG used for new trips. |

## Screen Navigation Diagram

```
                         +------------------+  gear  +------------+
                         |       Home       |------->|  Settings  |
                         +------------------+        +------------+
                           |              |
            "Start Trip"   |              |  "View All Trips"
                           v              v
              +------------------+     +-----------------+
              | Trip in Progress |     |    My Trips     |
              +------------------+     +-----------------+
                           |                    |
             "Stop Trip"   v                    | tap row
              +------------------+    "Save"    v
              |  Trip Complete   |------->+-----------------+ "Edit" +-------------+
              | (enter purpose)  |        |   Trip Detail   |------->|  Edit Trip  |
              +------------------+        +-----------------+        +-------------+

   (Trip Complete and Edit Trip are the same screen: TripFormViewController)
```

All screens are on one `UINavigationController`. While a trip is recording, or a recorded trip is not yet saved, the Back button is hidden so the trip can't be lost by accident: the employee must Stop, Save, Cancel or Discard. Saving a new trip opens its detail screen, with Home underneath.

## Screenshots

_Add one screenshot of each screen from the iOS Simulator (tap **Demo Drive** on Home to simulate driving):_

1. Home
2. Trip in Progress
3. Trip Complete
4. Trip Detail
5. My Trips
6. Settings

## Not Yet Implemented (planned for later milestones)

- Live gas prices from an online source (the gas price is set in Settings for now)
- A manager view for approving trips and marking them paid
- SwiftUI version of selected screens (Milestone 2)
