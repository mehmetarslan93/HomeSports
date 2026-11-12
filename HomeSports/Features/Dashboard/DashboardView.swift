import SwiftUI
import SwiftData

struct DashboardView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppRouter.self) private var router
    @Query(sort: \WorkoutProgram.createdAt, order: .reverse) private var programs: [WorkoutProgram]
    @Query(sort: \WorkoutSession.startedAt, order: .reverse) private var sessions: [WorkoutSession]
    @State private var viewModel = DashboardViewModel()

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
            .navigationTitle("Bugün")
        }
    }

    // MARK: Kartlar

    private func nextWorkoutCard(_ day: ProgramDay, program: WorkoutProgram) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("SIRADAKİ ANTRENMAN")
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.accent)
            VStack(alignment: .leading, spacing: 4) {
                Text(day.title).font(.title.bold())
                Text("\(day.focus) · \(program.name)")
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
                Label("ANTRENMANI BAŞLAT", systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .card()
    }

    private func resumeCard(_ session: WorkoutSession) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("DEVAM EDEN ANTRENMAN")
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.accent)
            Text(session.title).font(.title.bold())
            Text("\(session.completedSetCount)/\(session.totalSetCount) set tamamlandı")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button {
                router.resume(session)
            } label: {
                Label("DEVAM ET", systemImage: "play.fill")
            }
            .buttonStyle(PrimaryButtonStyle())

            Button("Bu antrenmanı sil", role: .destructive) {
                context.delete(session)
                try? context.save()
            }
            .font(.subheadline)
            .frame(maxWidth: .infinity)
        }
        .card()
    }

    private func weekCard(_ summary: WeeklySummary) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Bu Hafta").font(.headline)

            HStack {
                ForEach(summary.days) { day in
                    VStack(spacing: 6) {
                        Text(day.label)
                            .font(.caption)
                            .foregroundStyle(day.isToday ? Theme.accent : .secondary)
                        Circle()
                            .fill(day.isDone ? Theme.success : Color(.tertiarySystemFill))
                            .frame(width: 30, height: 30)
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
                StatView(value: "\(summary.workoutCount)", label: "Antrenman")
                StatView(value: "\(summary.totalSets)", label: "Set")
                StatView(value: summary.totalVolume.kgText, label: "Hacim (kg)")
            }
        }
        .card()
    }

    private var recentCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Son Antrenmanlar").font(.headline)
            if finished.isEmpty {
                Text("Henüz tamamlanmış antrenman yok. İlkini bugün yap!")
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
