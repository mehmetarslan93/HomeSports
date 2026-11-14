import SwiftUI

struct ExerciseDetailView: View {
    let exercise: Exercise

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    Label(L("Hareket Simülasyonu", "Movement Simulation"), systemImage: "figure.strengthtraining.functional")
                        .font(.headline)
                    FormSimulationView(exercise: exercise)
                }
                .card()

                VStack(alignment: .leading, spacing: 10) {
                    infoRow(L("Ana kas", "Primary muscle"), exercise.primaryMuscle.title)
                    if !exercise.secondaryMuscles.isEmpty {
                        infoRow(L("Yardımcı kaslar", "Secondary muscles"),
                                exercise.secondaryMuscles.map(\.title).joined(separator: ", "))
                    }
                    infoRow(L("Ekipman", "Equipment"), exercise.equipment.summaryText())
                }
                .card()

                VStack(alignment: .leading, spacing: 12) {
                    Text(L("Nasıl yapılır?", "How to do it")).font(.headline)
                    ForEach(Array(exercise.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(index + 1)")
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                                .frame(width: 26, height: 26)
                                .background(Theme.accentGradient, in: Circle())
                            Text(step)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .card()

                VStack(alignment: .leading, spacing: 12) {
                    Text(L("Dikkat et", "Watch out")).font(.headline)
                    ForEach(exercise.tips, id: \.self) { tip in
                        Label {
                            Text(tip).fixedSize(horizontal: false, vertical: true)
                        } icon: {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.yellow)
                        }
                    }
                }
                .card()

                if let url = exercise.videoURL {
                    Link(destination: url) {
                        Label(L("Videolu anlatımı izle", "Watch a video tutorial"), systemImage: "play.rectangle.fill")
                    }
                    .buttonStyle(SecondaryButtonStyle(minHeight: 54))
                }
            }
            .padding()
        }
        .background(Theme.background)
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func infoRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title).foregroundStyle(.secondary)
            Spacer(minLength: 12)
            Text(value).multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
    }
}
