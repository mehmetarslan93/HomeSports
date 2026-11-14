import SwiftUI
import SwiftData

struct RootView: View {
    @Environment(\.modelContext) private var context
    @Query private var programs: [WorkoutProgram]

    var body: some View {
        Group {
            if programs.isEmpty {
                NavigationStack {
                    ProgramBuilderView(purpose: .firstPerson)
                }
            } else {
                MainTabView()
            }
        }
        .environment(\.locale, L10n.locale)
        .task { PeopleMigration.run(in: context) }
    }
}

struct MainTabView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router

        TabView {
            DashboardView()
                .tabItem { Label(L("Ana Sayfa", "Home"), systemImage: "house.fill") }
            ProgramView()
                .tabItem { Label(L("Program", "Program"), systemImage: "list.bullet.clipboard.fill") }
            ExerciseLibraryView()
                .tabItem { Label(L("Kütüphane", "Library"), systemImage: "books.vertical.fill") }
            InsightsView()
                .tabItem { Label(L("İlerleme", "Progress"), systemImage: "chart.line.uptrend.xyaxis") }
            HistoryView()
                .tabItem { Label(L("Geçmiş", "History"), systemImage: "clock.arrow.circlepath") }
        }
        .fullScreenCover(
            item: $router.activeSession,
            onDismiss: { router.flushPendingDiscard(in: context) }
        ) { session in
            ActiveWorkoutView(session: session, context: context)
                .environment(router)
                .environment(\.locale, L10n.locale)
                .tint(Theme.accent)
        }
    }
}
