//
//  RouteMapView.swift
//  TravelReimbursement
//
//  Map that draws a trip's GPS route as a line, with Start and End pins
//  once the trip is finished.
//

import MapKit

final class RouteMapView: MKMapView {

    private var routeLine: MKPolyline?

    override init(frame: CGRect) {
        super.init(frame: frame)
        delegate = self
        layer.cornerRadius = Theme.cornerRadius
        clipsToBounds = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// Draws the route line. While a trip is recording the map follows the
    /// user; for a finished trip pass `finished: true` to add pins and zoom to fit.
    func showRoute(_ coordinates: [CLLocationCoordinate2D], finished: Bool, animated: Bool = false) {
        if let old = routeLine {
            removeOverlay(old)
        }
        removeAnnotations(annotations.filter { $0 is MKPointAnnotation })

        guard !coordinates.isEmpty else {
            routeLine = nil
            return
        }

        let line = MKPolyline(coordinates: coordinates, count: coordinates.count)
        addOverlay(line)
        routeLine = line

        guard finished, let first = coordinates.first, let last = coordinates.last else { return }

        let start = MKPointAnnotation()
        start.coordinate = first
        start.title = "Start"
        let end = MKPointAnnotation()
        end.coordinate = last
        end.title = "End"
        addAnnotations([start, end])

        if coordinates.count == 1 {
            setRegion(MKCoordinateRegion(center: first, latitudinalMeters: 800, longitudinalMeters: 800),
                      animated: animated)
        } else {
            let padding = UIEdgeInsets(top: 40, left: 40, bottom: 40, right: 40)
            setVisibleMapRect(line.boundingMapRect, edgePadding: padding, animated: animated)
        }
    }
}

// MARK: - MKMapViewDelegate

extension RouteMapView: MKMapViewDelegate {

    func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
        guard let line = overlay as? MKPolyline else {
            return MKOverlayRenderer(overlay: overlay)
        }
        let renderer = MKPolylineRenderer(polyline: line)
        renderer.strokeColor = Theme.Colors.primary
        renderer.lineWidth = 5
        return renderer
    }

    func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
        guard annotation is MKPointAnnotation else { return nil }  // keep the default blue dot for the user
        let id = "RoutePin"
        let view = mapView.dequeueReusableAnnotationView(withIdentifier: id) as? MKMarkerAnnotationView
            ?? MKMarkerAnnotationView(annotation: annotation, reuseIdentifier: id)
        view.annotation = annotation
        let isStart = annotation.title == "Start"
        view.markerTintColor = isStart ? .systemGreen : .systemRed
        view.glyphImage = UIImage(systemName: isStart ? "car.fill" : "flag.checkered")
        return view
    }
}
