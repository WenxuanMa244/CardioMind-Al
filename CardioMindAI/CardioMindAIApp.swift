import SwiftUI

@main
struct CardioMindAIApp: App {
    @StateObject private var appState = AppState()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .tint(CardioTheme.primaryColor)
                .task {
                    await appState.initialize()
                }
        }
    }
}

@MainActor
final class AppState: ObservableObject {
    @Published var isInitialized = false
    @Published var currentPatient: Patient?
    
    let databaseManager = DatabaseManager.shared
    
    func initialize() async {
        do {
            try databaseManager.openDatabase()
            isInitialized = true
        } catch {
            print("Database initialization failed: \(error)")
        }
    }
    
    func setCurrentPatient(_ patient: Patient) {
        currentPatient = patient
    }
}
