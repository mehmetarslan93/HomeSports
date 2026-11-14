import SwiftUI
import SwiftData

struct HistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(
        filter: #Predicate<WorkoutSession> { $0.finishedAt != nil },
        sort: \WorkoutSession.startedAt,
        order: .reverse
    ) private var allSessions: [WorkoutSession]
    @Query private var profiles: [UserProfile]

    private var sessions: [WorkoutSession] { allSessions.owned(by: profiles.active) }

    var body: some View {
        NavigationStack {
            List {
                ForEach(sessions) { session in
                    NavigationLink {
                        SessionDetailView(session: session)
                    } label: {
                        SessionRow(session: session)
                    }
                }
                .onDelete { offsets in
                    for index in offsets {
                        context.delete(sessions[index])
                    }
                    try? context.save()
                }
            }
            .overlay {
                if sessions.isEmpty {
                    ContentUnavailableView(
                        L("Henüz antrenman yok", "No workouts yet"),
                        systemImage: "figure.strengthtraining.traditional",
                        description: Text(L("Tamamladığın antrenmanlar burada listelenir.",
                                            "Your completed workouts are listed here."))
                    )
                }
            }
            .navigationTitle(L("Geçmiş", "History"))
            .toolbar { ToolbarItem(placement: .topBarTrailing) { PersonMenuButton() } }
        }
    }
}

struct SessionRow: View {
    let session: WorkoutSession

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(session.displayTitle).font(.headline)
                Text(session.startedAt.localized(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(session.completedSetCount) \(L("set", "sets")) · \(session.duration.durationText)")
                    .font(.subheadline)
                Text("\(session.totalVolume.kgText) kg \(L("hacim", "volume"))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .monospacedDigit()
        }
        .contentShape(Rectangle())
    }
}

struct SessionDetailView: View {
    let session: WorkoutSession

    var body: some View {
        List {
            Section {
                LabeledContent(L("Tarih", "Date"), value: session.startedAt.localized(date: .long, time: .shortened))
                LabeledContent(L("Süre", "Duration"), value: session.duration.durationText)
                LabeledContent(L("Toplam hacim", "Total volume"), value: "\(session.totalVolume.kgText) kg")
            }

            ForEach(session.sortedExercises.filter { !$0.completedSets.isEmpty }) { exercise in
                Section(exercise.displayName) {
                    ForEach(Array(exercise.completedSets.enumerated()), id: \.element.persistentModelID) { index, set in
                        HStack {
                            Text("Set \(index + 1)").foregroundStyle(.secondary)
                            Spacer()
                            Text(SetFormat.text(weight: set.weight, reps: set.reps))
                                .monospacedDigit()
                        }
                    }
                }
            }
        }
        .navigationTitle(session.displayTitle)
        .navigationBarTitleDisplayMode(.inline)
    }
}
