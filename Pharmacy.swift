import Foundation
import CoreLocation

struct Place: Decodable, Identifiable {
    let name: String
    let coordinate: CLLocationCoordinate2D
    let hours: [String]
    var id: String { "\(name)-\(coordinate.latitude)-\(coordinate.longitude)" }

    init(from decoder: Decoder) throws {
        var row = try decoder.unkeyedContainer()
        name = try row.decode(String.self)
        coordinate = CLLocationCoordinate2D(latitude: try row.decode(Double.self),
                                           longitude: try row.decode(Double.self))
        if row.isAtEnd { hours = [] } else { hours = try row.decode([String].self) }
    }

    var location: CLLocation {
        CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }
}

struct ResultRow: Identifiable {
    let place: Place
    let meters: Double
    var id: String { place.id }
    var distance: String {
        if meters < 1000 { return "\(Int(meters.rounded())) m" }
        return (meters / 1000).formatted(.number.precision(.fractionLength(1))) + " km"
    }
}

struct Directory {
    let stores: [Place]
    let towns: [Place]

    init() throws {
        guard let url = Bundle.main.url(forResource: "Places", withExtension: "json")
        else { throw CocoaError(.fileNoSuchFile) }
        let rows = try JSONDecoder().decode([[Place]].self, from: Data(contentsOf: url))
        guard rows.count == 2, !rows[0].isEmpty, !rows[1].isEmpty
        else { throw CocoaError(.fileReadCorruptFile) }
        stores = rows[0]
        towns = rows[1]
    }

    func nearest(to origin: CLLocation) -> [ResultRow] {
        let ranked = stores.map { ResultRow(place: $0, meters: $0.location.distance(from: origin)) }
        return Array(ranked.sorted { $0.meters < $1.meters }.prefix(8))
    }
}

extension Place {
    static let weekdays = ["Maanantai", "Tiistai", "Keskiviikko", "Torstai", "Perjantai", "Lauantai", "Sunnuntai"]
    func weekday(_ date: Date) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Helsinki")!
        return (calendar.component(.weekday, from: date) + 5) % 7
    }
    var checkURL: URL {
        var url = URLComponents(string: "https://www.google.com/maps/search/")!
        url.queryItems = [URLQueryItem(name: "api", value: "1"),
                          URLQueryItem(name: "query", value: "\(name) \(coordinate.latitude),\(coordinate.longitude)")]
        return url.url!
    }
}
