import SwiftUI

struct ExerciseDetailView: View {
    let exercise: Exercise

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    infoRow("Ana kas", exercise.primaryMuscle.title)
                    if !exercise.secondaryMuscles.isEmpty {
                        infoRow("Yardımcı kaslar", exercise.secondaryMuscles.map(\.title).joined(separator: ", "))
                    }
                    infoRow("Ekipman", exercise.equipment.isEmpty
                            ? "Vücut ağırlığı"
                            : exercise.equipment.map(\.title).sorted().joined(separator: ", "))
                }
                .card()

                if let url = exercise.videoURL {
                    Link(destination: url) {
                        Label("Videolu anlatımı izle", systemImage: "play.rectangle.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 52)
                    }
                    .buttonStyle(.borderedProminent)
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Nasıl yapılır?").font(.headline)
                    ForEach(Array(exercise.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(index + 1)")
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                                .frame(width: 26, height: 26)
                                .background(Theme.accent, in: Circle())
                            Text(step)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .card()

                VStack(alignment: .leading, spacing: 12) {
                    Text("Dikkat et").font(.headline)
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
