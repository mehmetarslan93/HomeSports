import SwiftUI
import SwiftData

struct HistoryView: View {
    @Environment(\.modelContext) private var context
    @Query(
        filter: #Predicate<WorkoutSession> { $0.finishedAt != nil },
        sort: \WorkoutSession.startedAt,
        order: .reverse
    ) private var sessions: [WorkoutSession]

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
                        "Henüz antrenman yok",
                        systemImage: "figure.strengthtraining.traditional",
                        description: Text("Tamamladığın antrenmanlar burada listelenir.")
                    )
                }
            }
            .navigationTitle("Geçmiş")
        }
    }
}

struct SessionRow: View {
    let session: WorkoutSession

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(session.title).font(.headline)
                Text(session.startedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(session.completedSetCount) set · \(session.duration.durationText)")
                    .font(.subheadline)
                Text("\(session.totalVolume.kgText) kg hacim")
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
                LabeledContent("Tarih", value: session.startedAt.formatted(date: .long, time: .shortened))
                LabeledContent("Süre", value: session.duration.durationText)
                LabeledContent("Toplam hacim", value: "\(session.totalVolume.kgText) kg")
            }

            ForEach(session.sortedExercises.filter { !$0.completedSets.isEmpty }) { exercise in
                Section(exercise.exerciseName) {
                    ForEach(Array(exercise.completedSets.enumerated()), id: \.element.persistentModelID) { index, set in
                        HStack {
                            Text("Set \(index + 1)").foregroundStyle(.secondary)
                            Spacer()
                            Text(set.weight > 0 ? "\(set.weight.kgText) kg × \(set.reps)" : "\(set.reps) tekrar")
                                .monospacedDigit()
                        }
                    }
                }
            }
        }
        .navigationTitle(session.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
