import SwiftUI

struct ExerciseDetailView: View {
    let exercise: Exercise

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let video = exercise.video {
                    ExerciseVideoCard(video: video)
                }

                muscleChips

                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(exercise.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(index + 1)")
                                .font(.subheadline.bold())
                                .foregroundStyle(.white)
                                .frame(width: 28, height: 28)
                                .background(Theme.accentGradient, in: Circle())
                            Text(step)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .card()

                VStack(alignment: .leading, spacing: 12) {
                    ForEach(exercise.tips, id: \.self) { tip in
                        Label {
                            Text(tip).fixedSize(horizontal: false, vertical: true)
                        } icon: {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                        }
                    }
                }
                .font(.subheadline)
                .card()
            }
            .padding()
        }
        .background(Theme.background)
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Kaslar, ekipman ve (hamilelikte) trimesterler: yazı yerine simgeli etiketler.
    private var muscleChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Chip(icon: exercise.primaryMuscle.symbol, text: exercise.primaryMuscle.title, prominent: true)
                ForEach(exercise.secondaryMuscles) { muscle in
                    Chip(icon: nil, text: muscle.title, prominent: false)
                }
                Chip(icon: exercise.equipment.isEmpty ? "figure.stand" : "dumbbell.fill",
                     text: exercise.equipment.summaryText(separator: " + "), prominent: false)
                if exercise.isPrenatal {
                    Chip(icon: "heart.fill",
                         text: exercise.trimesters.map(\.rawValue).sorted().map { "\($0)" }.joined(separator: "·") + ". trim.",
                         prominent: false)
                }
            }
        }
    }
}

private struct Chip: View {
    let icon: String?
    let text: String
    let prominent: Bool

    var body: some View {
        HStack(spacing: 6) {
            if let icon { Image(systemName: icon) }
            Text(text)
        }
        .font(.subheadline.weight(prominent ? .semibold : .regular))
        .foregroundStyle(prominent ? Color.white : Color.primary)
        .padding(.horizontal, 12)
        .frame(minHeight: 34)
        .background {
            if prominent {
                Capsule().fill(Theme.accentGradient)
            } else {
                Capsule().fill(Theme.card)
            }
        }
    }
}
