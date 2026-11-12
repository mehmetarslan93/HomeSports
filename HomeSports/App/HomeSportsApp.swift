import SwiftUI
import SwiftData

@main
struct HomeSportsApp: App {
    @State private var router = AppRouter()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(router)
                .tint(Theme.accent)
        }
        .modelContainer(for: [
            UserProfile.self,
            WorkoutProgram.self,
            ProgramDay.self,
            PlannedExercise.self,
            WorkoutSession.self,
            LoggedExercise.self,
            LoggedSet.self
        ])
    }
}
