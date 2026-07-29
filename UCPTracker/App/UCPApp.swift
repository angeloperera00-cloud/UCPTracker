import SwiftUI
import SwiftData

@main
struct UCPApp: App {
    let container: ModelContainer
    @State private var trackingSession = TrackingSession()
    @State private var permissions = PermissionsService.shared

    init() {
        do {
            container = try ModelContainer(for: OperatorProfile.self,
                                           DogProfile.self,
                                           RescueTeam.self,
                                           SearchOperation.self,
                                           ExportedFileRecord.self)
        } catch {
            fatalError("Impossibile inizializzare il database locale: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(trackingSession)
                .environment(permissions)
                .tint(UCPColor.red)
                .onAppear {
                    trackingSession.configure(context: container.mainContext)
                }
        }
        .modelContainer(container)
    }
}
