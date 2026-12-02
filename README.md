# Mileage Pay — Travel Reimbursement Tracker

CPSC 411 final project: an iOS app that tracks employee travel mileage and calculates gas reimbursement.

**Reimbursement = (miles driven ÷ vehicle MPG) × gas price per gallon**

## How It Works

1. The employee opens the app and taps **Start Trip**.
2. They drive. The phone's GPS records the route and adds up the miles, even with the screen locked. The screen shows a live map, miles, time and pay so far.
3. They tap **Stop Trip**. The app asks **what the trip was for**, looks up the start and end addresses, and shows the calculation.
4. They tap **Save**. The trip is saved as *Pending*, and they can **Submit for Reimbursement** from its detail screen.

The gas price and vehicle MPG used in the formula are set on the **Settings** screen (gear icon on Home). Each trip keeps the values it was calculated with.

## Screens

| Screen | File |
|--------|------|
| Home: Start Trip, totals | `Controllers/HomeViewController.swift` |
| Trip in Progress: live GPS tracking | `Controllers/TrackingViewController.swift` |
| Trip Complete / Edit Trip: purpose and calculation | `Controllers/TripFormViewController.swift` |
| Trip Detail: route map, calculation, submit | `Controllers/TripDetailViewController.swift` |
| My Trips: list with status filter | `Controllers/TripListViewController.swift` |
| Settings: gas price and MPG | `Controllers/SettingsViewController.swift` |

## Project Structure

```
TravelReimbursement/
├── App/          AppDelegate, SceneDelegate (creates the window and navigation controller)
├── Controllers/  The screens
├── Models/       Trip, TripStore (saves trips to trips.json on the phone)
├── Services/     LocationTracker (Core Location: records GPS and adds up the distance), DemoDrive (pretend drive, debug builds only)
├── Views/        Reusable views: cards, route map, calculation, table cell, form field, status badge
└── Utilities/    Theme (colors, fonts, spacing, buttons), Formatters
TravelReimbursement-Info.plist   Turns on background location so tracking keeps running when the phone is locked
```

Built **programmatically with UIKit** (no storyboard), with Auto Layout, UIStackView, UITableView, UINavigationController, Core Location and MapKit.

## How to Run

1. Requires **Xcode 16 or later**.
2. Open `TravelReimbursement.xcodeproj`.
3. Pick an iPhone simulator and press **Run** (⌘R).

### Demo Drive (for presentations)

When you run the app from Xcode, the Home screen has a **Demo Drive (Simulated GPS)** button. It plays a drive along real roads, from Cal State Fullerton to Irvine Spectrum (about 21 miles). It runs at 15× speed, so the drive takes about 1½ minutes, and needs no location permission or Simulator settings. Its pretend GPS points go through the same distance counting as a real trip. When the screen says "Arrived", or any time before, tap **Stop Trip**, enter a purpose and save. The button is left out of Release builds (`#if DEBUG`), so real employees never see it.

### Testing real GPS tracking in the Simulator

The Simulator doesn't move on its own, so give it a simulated drive:

1. Tap **Start Trip** and allow location access.
2. In the Simulator menu choose **Features → Location → Freeway Drive** (or **City Run**).
3. Watch the miles go up, then tap **Stop Trip**, enter a purpose and save.

On a real iPhone, just start a trip and drive.

New `.swift` files added to the `TravelReimbursement` folder are picked up by Xcode automatically.
