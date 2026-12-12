import SwiftUI

struct RootView: View {
    @EnvironmentObject var container: AppContainer
    var body: some View {
        switch container.session {
        case .signedOut:
            SignInView(viewModel: SignInViewModel(auth: container.authService, onSignedIn: { container.session = .needsOnboarding }),
                       onGuest: { container.session = .needsOnboarding })
        case .needsOnboarding:
            OnboardingView(onDone: { container.session = .signedIn })
        case .signedIn:
            MainTabView()
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            NavigationStack { HomeView() }
                .tabItem { Label("Home", systemImage: "house.fill") }
            NavigationStack { MapView() }
                .tabItem { Label("Navigate", systemImage: "map.fill") }
            NavigationStack { TripPlannerView() }
                .tabItem { Label("Plan", systemImage: "route") }
            NavigationStack { ChargingDiscoveryView() }
                .tabItem { Label("Charge", systemImage: "bolt.car.fill") }
            NavigationStack { FavoritesView() }
                .tabItem { Label("Saved", systemImage: "bookmark.fill") }
        }
    }
}

struct SignInView: View {
    @ObservedObject var viewModel: SignInViewModel
    let onGuest: () -> Void
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "bolt.car.fill").font(.system(size: 64)).foregroundStyle(.green)
            Text("EV Family Navigator").font(.largeTitle.bold())
            Text("Family-first EV navigation, charging and stops.").multilineTextAlignment(.center).foregroundStyle(.secondary)
            Button("Continue with Apple") { Task { await viewModel.signIn() } }
                .buttonStyle(.borderedProminent).controlSize(.large)
            Button("Continue as guest") { onGuest() }
                .buttonStyle(.bordered).controlSize(.large)
            if let e = viewModel.error { Text(e).foregroundStyle(.red).font(.footnote) }
        }.padding()
    }
}
struct OnboardingView: View {
    let onDone: () -> Void
    @State private var step = 0
    var body: some View {
        VStack(spacing: 20) {
            Text(["Add your vehicle", "Add your children", "Set home & favourites"][step]).font(.title2.bold())
            Text(["Battery size and connectors drive every plan.", "Ages drive family-stop and comfort scoring.", "One tap to navigate home."][step]).foregroundStyle(.secondary)
            Button(step < 2 ? "Next" : "Start navigating") { if step < 2 { step += 1 } else { onDone() } }
                .buttonStyle(.borderedProminent)
        }.padding()
    }
}
