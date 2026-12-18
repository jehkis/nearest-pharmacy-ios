import CoreLocation
import Combine

final class Locator: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    @Published private(set) var busy = false
    @Published var warning: String?
    var onFix: ((CLLocation) -> Void)?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func locate() {
        warning = nil
        busy = true
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else {
            locationManagerDidChangeAuthorization(manager)
        }
    }

    func cancel() {
        busy = false
        warning = nil
        manager.stopUpdatingLocation()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard busy else { return }
        switch manager.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse: manager.requestLocation()
        case .notDetermined: break
        default:
            busy = false
            warning = "Sijaintilupa puuttuu. Valitse piste kartalta tai hae paikkakuntaa."
        }
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard busy else { return }
        busy = false
        guard let last = locations.last, last.horizontalAccuracy >= 0,
              abs(last.timestamp.timeIntervalSinceNow) < 120 else {
            warning = "Tuoretta sijaintia ei löytynyt. Yritä uudelleen."
            return
        }
        onFix?(last)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        guard busy else { return }
        busy = false
        warning = "Paikannus epäonnistui. Valitse kartalta tai hae paikkakuntaa."
    }
}
