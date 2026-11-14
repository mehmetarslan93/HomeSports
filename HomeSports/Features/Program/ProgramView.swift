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
                                Label(L("Bu günü başlat", "Start this day"), systemImage: "play.fill")
                            }
                            .buttonStyle(SecondaryButtonStyle(minHeight: 46))
                            .listRowInsets(EdgeInsets(top: 8, leading: 12, bottom: 8, trailing: 12))
                        } header: {
                            Text("\(L("Gün", "Day")) \(day.order + 1) · \(day.displayTitle)")
                        } footer: {
                            Text(day.displayFocus)
                        }
                    }
                }
            }
            .navigationTitle(programs.first?.displayName ?? L("Program", "Program"))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showBuilder = true
                    } label: {
                        Label(L("Yeni Program", "New Program"), systemImage: "slider.horizontal.3")
                    }
                }
            }
            .sheet(isPresented: $showBuilder) {
                NavigationStack {
                    ProgramBuilderView(isOnboarding: false)
                }
                .environment(\.locale, L10n.locale)
            }
        }
    }
}
