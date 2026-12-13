import SwiftUI

struct RootView: View {
    @EnvironmentObject var container: AppContainer
    var body: some View {
        switch container.session {
        case .signedOut:
            SignInView(viewModel: SignInViewModel(auth: container.authService, onSignedIn: { container.session = .needsOnboarding }),
                       onGuest: { container.session = .needsOnboarding })
        case .needsOnboarding:
            OnboardingView(onDone: { container.session = .signedIn }).preferredColorScheme(.dark)
        case .signedIn:
            MainTabView().preferredColorScheme(.dark)
        }
    }
}

struct MainTabView: View {
    @EnvironmentObject var container: AppContainer
    var body: some View {
        TabView(selection: $container.selectedTab) {
            NavigationStack { HomeView() }
                .tabItem { Label("Home", systemImage: "house.fill") }
                .tag(0)
            NavigationStack { MapView() }
                .tabItem { Label("Navigate", systemImage: "map.fill") }
                .tag(1)
            NavigationStack { TripPlannerView() }
                .tabItem { Label("Plan", systemImage: "signpost.right.fill") }
                .tag(2)
            NavigationStack { ChargingDiscoveryView() }
                .tabItem { Label("Charge", systemImage: "bolt.car.fill") }
                .tag(3)
            NavigationStack { ParkingDiscoveryView() }
                .tabItem { Label("Parking", systemImage: "parkingsign.square.fill") }
                .tag(4)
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
