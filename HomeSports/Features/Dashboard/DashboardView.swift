import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppRouter.self) private var router
    @Query(sort: \WorkoutProgram.createdAt, order: .reverse) private var programs: [WorkoutProgram]
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]
    @State private var viewModel = DashboardViewModel()
    @State private var showSettings = false

    private var unfinished: WorkoutSession? { sessions.first { !$0.isFinished } }
    private var finished: [WorkoutSession] { sessions.filter(\.isFinished) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if let unfinished {
                        resumeCard(unfinished)
                    } else if let program = programs.first,
                              let day = viewModel.nextDay(in: program, sessions: sessions) {
                        nextWorkoutCard(day, program: program)
                    }

                    weekCard(viewModel.weeklySummary(sessions: sessions))
                    recentCard
                }
                .padding()
            }
            .background(Theme.background)
            .navigationTitle(L("Bugün", "Today"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape.fill")
                    }
                    .accessibilityLabel(L("Ayarlar", "Settings"))
                }
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .environment(\.locale, L10n.locale)
            }
        }
    }

    // MARK: Kartlar

    private func nextWorkoutCard(_ day: ProgramDay, program: WorkoutProgram) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Eyebrow(text: L("SIRADAKİ ANTRENMAN", "NEXT WORKOUT"))
            VStack(alignment: .leading, spacing: 4) {
                Text(day.displayTitle).font(.title.bold())
                Text("\(day.displayFocus) · \(program.displayName)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 6) {
                ForEach(day.sortedExercises) { planned in
                    HStack {
                        Text(planned.exercise?.name ?? "—")
                        Spacer(minLength: 8)
                        Text(planned.prescriptionText)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    .font(.subheadline)
                }
            }

            Button {
                router.start(day: day, in: context)
            } label: {
                Label(L("ANTRENMANI BAŞLAT", "START WORKOUT"), systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .heroCard()
    }

    private func resumeCard(_ session: WorkoutSession) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Eyebrow(text: L("DEVAM EDEN ANTRENMAN", "WORKOUT IN PROGRESS"))
            Text(session.displayTitle).font(.title.bold())
            Text(L("\(session.completedSetCount)/\(session.totalSetCount) set tamamlandı",
                   "\(session.completedSetCount)/\(session.totalSetCount) sets completed"))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button {
                router.resume(session)
            } label: {
                Label(L("DEVAM ET", "RESUME"), systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButtonStyle())

            Button(L("Bu antrenmanı sil", "Delete this workout"), role: .destructive) {
                context.delete(session)
                try? context.save()
            }
            .font(.subheadline)
            .frame(maxWidth: .infinity)
        }
        .heroCard()
    }

    private func weekCard(_ summary: WeeklySummary) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(L("Bu Hafta", "This Week")).font(.headline)
                Spacer()
                if summary.weekStreak > 1 {
                    Label(L("\(summary.weekStreak) hafta seri", "\(summary.weekStreak)-week streak"), systemImage: "flame.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Theme.accentGradient, in: Capsule())
                }
            }

            HStack {
                ForEach(summary.days) { day in
                    VStack(spacing: 6) {
                        Text(day.label)
                            .font(.caption)
                            .foregroundStyle(day.isToday ? Theme.accent : Color.secondary)
                        Circle()
                            .fill(day.isDone ? AnyShapeStyle(Theme.successGradient) : AnyShapeStyle(Theme.inset))
                            .frame(width: 32, height: 32)
                            .overlay {
                                if day.isDone {
                                    Image(systemName: "checkmark")
                                        .font(.caption.bold())
                                        .foregroundStyle(.white)
                                }
                            }
                            .overlay {
                                if day.isToday {
                                    Circle().stroke(Theme.accent, lineWidth: 2).padding(-3)
                                }
                            }
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            HStack {
                StatView(value: "\(summary.workoutCount)", label: L("Antrenman", "Workouts"))
                StatView(value: "\(summary.totalSets)", label: L("Set", "Sets"))
                StatView(value: summary.totalVolume.kgText, label: L("Hacim (kg)", "Volume (kg)"))
            }
        }
        .card()
    }

    private var recentCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("Son Antrenmanlar", "Recent Workouts")).font(.headline)
            if finished.isEmpty {
                Text(L("Henüz tamamlanmış antrenman yok. İlkini bugün yap!",
                       "No completed workouts yet. Do your first one today!"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(finished.prefix(3)) { session in
                    NavigationLink {
                        SessionDetailView(session: session)
                    } label: {
                        SessionRow(session: session)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .card()
    }
}

struct StatView: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.title2.bold())
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
