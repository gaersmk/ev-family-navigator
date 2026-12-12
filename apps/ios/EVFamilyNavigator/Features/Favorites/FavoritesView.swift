import SwiftUI
struct FavoritesView: View {
    @EnvironmentObject var container: AppContainer
    var body: some View {
        List {
            ForEach(container.favoritesService.favorites) { f in
                HStack {
                    Image(systemName: f.kind == .home ? "house.fill" : f.kind == .work ? "briefcase.fill" : "mappin.circle.fill")
                    VStack(alignment: .leading) { Text(f.name).font(.headline).lineLimit(1); if let a = f.address { Text(a).font(.caption).foregroundStyle(.secondary).lineLimit(1) } }
                    Spacer()
                    NavigationLink("Go") { MapView() }.buttonStyle(.bordered).fixedSize()
                }
            }.onDelete { idx in
                for i in idx { Task { await container.favoritesService.remove(container.favoritesService.favorites[i]) } }
            }
            if container.favoritesService.favorites.isEmpty {
                Text("No saved places yet. Save home, work, chargers and family stops here.").foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Saved")
        .task { await container.favoritesService.load() }
        .toolbar { NavigationLink(destination: ParkingDiscoveryView()) { Text("Parking") } }
    }
}
