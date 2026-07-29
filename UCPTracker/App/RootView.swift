import SwiftUI
import SwiftData

/// Schermata di avvio + navigazione principale a schede.
struct RootView: View {
    @State private var showLaunch = true

    var body: some View {
        ZStack {
            MainTabView()
            if showLaunch {
                LaunchView()
                    .transition(.opacity)
            }
        }
        .task {
            try? await Task.sleep(for: .seconds(1.6))
            withAnimation(.easeOut(duration: 0.4)) {
                showLaunch = false
            }
        }
    }
}

struct LaunchView: View {
    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            UCPLogo(height: 180)
            Text(UCPBrand.shortName)
                .font(.title.weight(.bold))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
            Text(UCPBrand.subtitle)
                .font(.headline)
                .foregroundStyle(.white.opacity(0.8))
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding(32)
        .ucpBackground()
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem { Label("Inizio", systemImage: "house.fill") }
            MapTabView()
                .tabItem { Label("Mappa", systemImage: "map.fill") }
            TracksView()
                .tabItem { Label("Tracce", systemImage: "point.topleft.down.to.point.bottomright.curvepath.fill") }
            AlertsView()
                .tabItem { Label("Allarmi", systemImage: "bell.fill") }
            MoreView()
                .tabItem { Label("Altro", systemImage: "ellipsis") }
        }
        .toolbarBackground(UCPColor.navyLight, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarColorScheme(.dark, for: .tabBar)
    }
}

@MainActor
private func makeRootPreview() -> some View {
    let container: ModelContainer = try! ModelContainer(
        for: OperatorProfile.self,
             DogProfile.self,
             RescueTeam.self,
             SearchOperation.self,
             ExportedFileRecord.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    let trackingSession = TrackingSession()
    trackingSession.configure(context: container.mainContext)

    return RootView()
        .environment(trackingSession)
        .environment(PermissionsService.shared)
        .tint(UCPColor.red)
        .modelContainer(container)
}

#Preview {
    makeRootPreview()
}
