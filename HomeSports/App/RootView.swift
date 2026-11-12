import SwiftUI
import SwiftData

struct RootView: View {
    @Query private var programs: [WorkoutProgram]

    var body: some View {
        if programs.isEmpty {
            NavigationStack {
                ProgramBuilderView(isOnboarding: true)
            }
        } else {
            MainTabView()
        }
    }
}

struct MainTabView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router

        TabView {
            DashboardView()
                .tabItem { Label("Ana Sayfa", systemImage: "house.fill") }
            ProgramView()
                .tabItem { Label("Program", systemImage: "list.bullet.clipboard.fill") }
            ExerciseLibraryView()
                .tabItem { Label("Kütüphane", systemImage: "books.vertical.fill") }
            HistoryView()
                .tabItem { Label("Geçmiş", systemImage: "clock.arrow.circlepath") }
        }
        .fullScreenCover(
            item: $router.activeSession,
            onDismiss: { router.flushPendingDiscard(in: context) }
        ) { session in
            ActiveWorkoutView(session: session, context: context)
                .environment(router)
                .tint(Theme.accent)
        }
    }
}
