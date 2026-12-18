import Foundation
import CoreLocation

struct Place: Decodable, Identifiable {
    let name: String
    let coordinate: CLLocationCoordinate2D
    var id: String { "\(name)-\(coordinate.latitude)-\(coordinate.longitude)" }

    init(from decoder: Decoder) throws {
        var row = try decoder.unkeyedContainer()
        name = try row.decode(String.self)
        coordinate = CLLocationCoordinate2D(latitude: try row.decode(Double.self),
                                           longitude: try row.decode(Double.self))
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
