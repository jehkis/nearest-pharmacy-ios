import SwiftUI
import MapKit

@main
struct LahellaApp: App {
    private let directory = try? Directory()
    var body: some Scene {
        WindowGroup {
            if let directory {
                FinderView(directory: directory)
            } else {
                ContentUnavailableView("Apteekkitiedot puuttuvat", systemImage: "exclamationmark.triangle")
            }
        }
    }
}

struct FinderView: View {
    let directory: Directory
    @StateObject private var locator = Locator()
    @State private var origin = CLLocation(latitude: 60.16952, longitude: 24.93545)
    @State private var label = "Esimerkki · Helsinki"
    @State private var rows: [ResultRow] = []
    @Environment(\.scenePhase) private var phase
    @State private var onlyOpen = false
    @State private var selected = 0
    @State private var query = ""
    @State private var info = false
    @State private var camera: MapCameraPosition = .automatic
    @FocusState private var editing: Bool
    private let green = Color(red: 0.04, green: 0.39, blue: 0.31)

    private func move(_ location: CLLocation, _ title: String) {
        locator.cancel()
        editing = false
        query = ""
        origin = location
        label = title
        refresh(location, reset: true)
    }

    private func refresh(_ point: CLLocation, reset: Bool = false) {
        let next = directory.nearest(to: point, openAt: onlyOpen ? FinnishTime(Date()) : nil)
        if !reset && next.map({ $0.id }) == rows.map({ $0.id }) { return }
        rows = next
        focus(0)
    }

    private func focus(_ index: Int) {
        selected = index
        let span = rows.indices.contains(index) ? max(900, rows[index].meters * 3.2) : 1800
        camera = .region(MKCoordinateRegion(center: origin.coordinate,
                                            latitudinalMeters: span, longitudinalMeters: span))
    }

    private var map: some View {
        MapReader { proxy in
            Map(position: $camera) {
                Annotation(label, coordinate: origin.coordinate) {
                    Circle().fill(.blue).frame(width: 18, height: 18)
                        .overlay(Circle().stroke(.white, lineWidth: 3)).shadow(radius: 3)
                }
                ForEach(rows.indices, id: \.self) { i in
                    Annotation("", coordinate: rows[i].place.coordinate) {
                        Button { selected = i } label: {
                            Text("\(i + 1)").bold()
                                .foregroundStyle(i == selected ? Color.black : Color.white)
                                .frame(width: 34, height: 34)
                                .background(i == selected ? Color.yellow : green, in: Circle())
                                .overlay(Circle().stroke(.white, lineWidth: 2)).shadow(radius: 2)
                        }.accessibilityLabel(rows[i].place.name)
                    }
                }
            }
            .mapStyle(.standard(pointsOfInterest: .excludingAll))
            .onTapGesture { point in
                guard let c = proxy.convert(point, from: .local) else { return }
                move(CLLocation(latitude: c.latitude, longitude: c.longitude), "Karttapiste")
            }
        }.frame(height: 280).clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var search: some View {
        VStack(alignment: .leading) {
            TextField("Hae paikkakuntaa", text: $query)
                .textFieldStyle(.roundedBorder).focused($editing).autocorrectionDisabled()
            if !query.isEmpty {
                let hits = directory.towns.filter { $0.name.lowercased().hasPrefix(query.lowercased()) }.prefix(5)
                if hits.isEmpty { Text("Ei osumia").foregroundStyle(.secondary) }
                ForEach(hits) { town in
                    Button(town.name) { move(town.location, town.name) }.padding(.vertical, 6)
                }
            }
        }
    }

    private func route(_ place: Place) {
        let start = MKMapItem(placemark: MKPlacemark(coordinate: origin.coordinate))
        start.name = label
        let end = MKMapItem(placemark: MKPlacemark(coordinate: place.coordinate))
        end.name = place.name
        MKMapItem.openMaps(with: [start, end], launchOptions: [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeWalking
        ])
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Button { locator.locate() } label: {
                        Label(locator.busy ? "Paikannetaan…" : "Käytä sijaintiani",
                              systemImage: "location.fill").frame(maxWidth: .infinity)
                    }.buttonStyle(.borderedProminent).controlSize(.large).disabled(locator.busy)
                    search
                    Toggle("Auki nyt", isOn: $onlyOpen)
                        .onChange(of: onlyOpen) { _, _ in refresh(origin, reset: true) }
                    if onlyOpen {
                        Text("Arvio Suomen ajan ja normaalien aukioloaikojen mukaan. Pyhinä ajat voivat poiketa. Puuttuvat tiedot on rajattu pois.")
                            .font(.footnote).foregroundStyle(.secondary)
                        if rows.isEmpty {
                            Text("Avoimia apteekkeja ei löytynyt. Näytä kaikki poistamalla rajaus.")
                        }
                    }
                    if let warning = locator.warning { Text(warning).font(.callout) }
                    Text(label + " · Linnuntietä").font(.subheadline).foregroundStyle(.secondary)
                    map
                    if let first = rows.first, first.meters > 50000 {
                        Text("Lähin Suomen aineiston osuma on yli 50 km päässä.")
                    }
                    ForEach(rows.indices, id: \.self) { i in
                        let row = rows[i]
                        VStack {
                            Button { focus(i) } label: {
                                HStack {
                                    Text("\(i + 1)").bold().foregroundStyle(.white)
                                        .frame(width: 30, height: 30).background(green, in: Circle())
                                    Text(row.place.name).bold().multilineTextAlignment(.leading)
                                    Spacer()
                                    Text(row.distance).font(.subheadline)
                                }.contentShape(Rectangle())
                            }.buttonStyle(.plain)
                            OpeningHours(place: row.place, selected: selected == i).id(row.id)
                            if selected == i {
                                Button { route(row.place) } label: {
                                    Label("Avaa reittiohjeet", systemImage: "arrow.triangle.turn.up.right.diamond")
                                        .frame(maxWidth: .infinity)
                                }.buttonStyle(.bordered)
                            }
                        }.padding(12).background(selected == i ? green.opacity(0.13) : Color.clear,
                                                  in: RoundedRectangle(cornerRadius: 16))
                    }
                }.padding()
            }
            .navigationTitle("Lähiapteekki")
            .toolbar { Button("Tietoa", systemImage: "info.circle") { info = true } }
            .onAppear {
                if rows.isEmpty { move(origin, label) }
                locator.onFix = { location in
                    move(location, "Oma sijainti (±\(Int(location.horizontalAccuracy)) m)")
                }
            }
            .background {
                TimelineView(.everyMinute) { tick in
                    Color.clear.onChange(of: tick.date) { _, _ in
                        if onlyOpen { refresh(origin) }
                    }
                }
            }
            .onChange(of: phase) { _, state in
                if state == .active && onlyOpen { refresh(origin) }
            }
            .onDisappear { locator.onFix = nil }
            .sheet(isPresented: $info) {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Tietoa palvelusta").font(.title2.bold())
                    Text("Valitse lähtöpiste napauttamalla karttaa tai hae paikkakuntaa. Etäisyydet lasketaan laitteella. Applen kartat ja reittihaku käyttävät verkkoa.")
                    Text("Suomen tiedoista voi puuttua apteekkeja. Tarkista aukiolo ennen lähtöä.")
                    Link("© OpenStreetMapin tekijät · ODbL · Geofabrik 17.12.2026", destination: URL(string: "https://www.openstreetmap.org/copyright")!)
                    Link("© GeoNames · CC BY 4.0", destination: URL(string: "https://www.geonames.org/")!)
                    Button("Sulje") { info = false }.buttonStyle(.borderedProminent)
                }.padding()
            }
        }.tint(green)
    }
}

private struct OpeningHours: View {
    let place: Place
    let selected: Bool

    var body: some View {
        TimelineView(.everyMinute) { context in
            let today = place.weekday(context.date)
            VStack(alignment: .leading, spacing: 8) {
                if place.hours.count == 7 {
                    Text("Tänään normaalisti · " + place.hours[today])
                        .font(.subheadline.weight(.medium))
                    if selected {
                        DisclosureGroup("Viikon aukioloajat") {
                            ForEach(0..<7, id: \.self) { i in
                                HStack {
                                    Text(Place.weekdays[i])
                                    Spacer()
                                    Text(place.hours[i])
                                }
                                .fontWeight(i == today ? .bold : .regular)
                                .monospacedDigit()
                            }
                            Text("Pyhinä ja poikkeuspäivinä ajat voivat muuttua.")
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    Text("Aukioloajat eivät ole tiedossa").foregroundStyle(.secondary)
                }
                if selected {
                    Link("Tarkista Google Mapsista ↗", destination: place.checkURL)
                }
            }.font(.footnote).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
