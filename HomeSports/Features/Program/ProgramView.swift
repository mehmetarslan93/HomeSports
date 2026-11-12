import SwiftUI
import SwiftData

struct ProgramView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppRouter.self) private var router
    @Query(sort: \WorkoutProgram.createdAt, order: .reverse) private var programs: [WorkoutProgram]
    @State private var showBuilder = false

    var body: some View {
        NavigationStack {
            List {
                if let program = programs.first {
                    ForEach(program.sortedDays) { day in
                        Section {
                            ForEach(day.sortedExercises) { planned in
                                if let exercise = planned.exercise {
                                    NavigationLink {
                                        ExerciseDetailView(exercise: exercise)
                                    } label: {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(exercise.name)
                                                Text(exercise.primaryMuscle.title)
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }
                                            Spacer(minLength: 8)
                                            Text(planned.prescriptionText)
                                                .font(.subheadline)
                                                .foregroundStyle(.secondary)
                                                .monospacedDigit()
                                        }
                                    }
                                }
                            }
                            Button {
                                router.start(day: day, in: context)
                            } label: {
                                Label("Bu günü başlat", systemImage: "play.fill")
                                    .fontWeight(.semibold)
                            }
                        } header: {
                            Text("Gün \(day.order + 1) · \(day.title)")
                        } footer: {
                            Text(day.focus)
                        }
                    }
                }
            }
            .navigationTitle(programs.first?.name ?? "Program")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showBuilder = true
                    } label: {
                        Label("Yeni Program", systemImage: "slider.horizontal.3")
                    }
                }
            }
            .sheet(isPresented: $showBuilder) {
                NavigationStack {
                    ProgramBuilderView(isOnboarding: false)
                }
            }
        }
    }
}
