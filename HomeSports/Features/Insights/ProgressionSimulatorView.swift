import SwiftUI
import Charts

/// Simülatörde seçilebilen hareket ve onun programdaki başlangıç değerleri.
struct SimulationCandidate: Identifiable, Equatable {
    let exercise: Exercise
    let sets: Int
    let repsMin: Int
    let repsMax: Int
    /// Hareketin programda haftada kaç kez geçtiği.
    let sessionsPerWeek: Int
    /// Son antrenmandaki en ağır set (kayıt yoksa 0).
    let lastWeight: Double

    var id: String { exercise.id }

    /// Programdaki hareketlerden (tekrarsız, program sırasıyla) aday listesi üretir.
    static func make(program: WorkoutProgram?, samples: [SetSample]) -> [SimulationCandidate] {
        guard let program else { return [] }
        let planned = program.sortedDays.flatMap(\.sortedExercises)
        var seen = Set<String>()
        return planned.compactMap { item -> SimulationCandidate? in
            guard let exercise = item.exercise, seen.insert(exercise.id).inserted else { return nil }
            return SimulationCandidate(
                exercise: exercise,
                sets: item.targetSets,
                repsMin: item.repsMin,
                repsMax: item.repsMax,
                sessionsPerWeek: planned.filter { $0.exerciseID == exercise.id }.count,
                lastWeight: ProgressAnalytics.history(samples, exerciseID: exercise.id).last?.topWeight ?? 0
            )
        }
    }
}

struct ProgressionSimulatorView: View {
    let candidates: [SimulationCandidate]

    @State private var selectedID = ""
    @State private var model = ProgressionSimulator(
        startWeight: 0, weightStep: 1, maxWeight: nil, sets: 3, repsMin: 8, repsMax: 12,
        sessionsPerWeek: 1, weeks: 12, pace: .realistic
    )
    @State private var limitEnabled = false
    @State private var limit: Double = 10

    private var selected: SimulationCandidate? { candidates.first { $0.id == selectedID } }
    private var isLoaded: Bool { selected?.exercise.isExternallyLoaded ?? true }

    private var result: ProgressionSimulator.Result {
        var configured = model
        configured.maxWeight = isLoaded && limitEnabled ? limit : nil
        if !isLoaded { configured.weightStep = 0 }
        return configured.run()
    }

    var body: some View {
        let outcome = result

        ScrollView {
            VStack(spacing: 16) {
                exerciseCard
                chartCard(outcome)
                summaryCard(outcome)
                inputsCard
            }
            .padding()
        }
        .background(Theme.background)
        .navigationTitle(L("İlerleme Simülatörü", "Progression Simulator"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if selectedID.isEmpty, let first = candidates.first { apply(first) }
        }
    }

    private func apply(_ candidate: SimulationCandidate) {
        selectedID = candidate.id
        model.sets = candidate.sets
        model.repsMin = candidate.repsMin
        model.repsMax = candidate.repsMax
        model.sessionsPerWeek = max(1, candidate.sessionsPerWeek)
        model.weightStep = candidate.exercise.weightStep
        model.startWeight = candidate.exercise.isExternallyLoaded ? candidate.lastWeight : 0
        limit = max(limit, model.startWeight)
    }

    // MARK: Kartlar

    private var exerciseCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("Hareket", "Exercise")).font(.headline)
            if candidates.isEmpty {
                Text(L("Programında hareket bulunamadı.", "No exercises found in your program."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Menu {
                    ForEach(candidates) { candidate in
                        Button(candidate.exercise.name) { apply(candidate) }
                    }
                } label: {
                    HStack {
                        Text(selected?.exercise.name ?? "—")
                            .font(.headline)
                            .multilineTextAlignment(.leading)
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down")
                    }
                    .foregroundStyle(Theme.accent)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 50)
                    .background(Theme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                Text(L("Hızı seç", "Choose the pace")).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                ChipPicker<ProgressionSimulator.Pace>(
                    options: ProgressionSimulator.Pace.allCases.map {
                        ChipPicker<ProgressionSimulator.Pace>.Option(value: $0, title: $0.title)
                    },
                    selection: $model.pace
                )
            }
        }
        .card()
    }

    private func chartCard(_ result: ProgressionSimulator.Result) -> some View {
        let showsWeight = (result.points.map(\.weight).max() ?? 0) > 0

        return VStack(alignment: .leading, spacing: 12) {
            Text(showsWeight ? L("Ağırlık (kg) · hafta hafta", "Weight (kg) · week by week")
                             : L("Toplam tekrar · hafta hafta", "Total reps · week by week"))
                .font(.headline)
            Chart(result.points) { point in
                let value = showsWeight ? point.weight : Double(point.totalReps)
                AreaMark(x: .value("week", point.week), y: .value("value", value))
                    .foregroundStyle(
                        LinearGradient(colors: [Theme.accent.opacity(0.35), Theme.accent.opacity(0.02)],
                                       startPoint: .top, endPoint: .bottom)
                    )
                    .interpolationMethod(.stepEnd)
                LineMark(x: .value("week", point.week), y: .value("value", value))
                    .foregroundStyle(Theme.accent)
                    .lineStyle(StrokeStyle(lineWidth: 3))
                    .interpolationMethod(.stepEnd)
                if let stall = result.stallWeek, stall == point.week {
                    RuleMark(x: .value("week", stall))
                        .foregroundStyle(Theme.calm)
                        .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 4]))
                }
            }
            .chartXScale(domain: 0...model.weeks)
            .frame(height: 200)
        }
        .card()
    }

    private func summaryCard(_ result: ProgressionSimulator.Result) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("\(model.weeks) Hafta Sonra", "After \(model.weeks) Weeks")).font(.headline)
            if let first = result.points.first, let last = result.points.last {
                HStack(spacing: 10) {
                    summaryTile(L("Şimdi", "Now"), first)
                    Image(systemName: "arrow.right")
                        .font(.headline)
                        .foregroundStyle(Theme.accent)
                    summaryTile(L("Tahmin", "Projected"), last)
                }
                if first.topSetOneRepMax > 0 {
                    let gain = (last.topSetOneRepMax / first.topSetOneRepMax - 1) * 100
                    Label(L("Tahmini güç artışı: %\(Int(gain.rounded()))", "Estimated strength gain: \(Int(gain.rounded()))%"),
                          systemImage: "bolt.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.success)
                }
            }
            if let stall = result.stallWeek {
                Label(L("\(stall). haftada ekipmanın yetmiyor: tek taraflı varyasyona geç, inişi 3–4 saniyeye yavaşlat ya da daha ağır ekipman al.",
                        "Your equipment runs out in week \(stall): switch to a single-limb variation, slow the lowering to 3–4 seconds, or get heavier equipment."),
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.subheadline)
                    .foregroundStyle(Theme.calm)
            }
            Text(L("Bu bir modeldir, söz değildir: uyku, beslenme ve düzen gerçek sonucu belirler.",
                   "This is a model, not a promise: sleep, nutrition and consistency decide the real outcome."))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .card()
    }

    private func summaryTile(_ title: String, _ point: ProgressionSimulator.Point) -> some View {
        VStack(spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(SetFormat.text(weight: point.weight, reps: point.reps.first ?? 0))
                .font(.headline)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text("\(point.reps.count) \(L("set", "sets"))").font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Theme.inset, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var inputsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L("Varsayımlar", "Assumptions")).font(.headline)
            if isLoaded {
                StepperRow(title: L("Başlangıç ağırlığı", "Starting weight"), value: "\(model.startWeight.kgText) kg",
                           onMinus: { model.startWeight = max(0, model.startWeight - stepSize) },
                           onPlus: { model.startWeight += stepSize })
                StepperRow(title: L("Artış adımı", "Weight step"), value: "\(model.weightStep.kgText) kg",
                           onMinus: { model.weightStep = max(0.5, model.weightStep - 0.5) },
                           onPlus: { model.weightStep += 0.5 })
            }
            StepperRow(title: L("Haftada kaç kez", "Times per week"), value: "\(model.sessionsPerWeek)",
                       onMinus: { model.sessionsPerWeek = max(1, model.sessionsPerWeek - 1) },
                       onPlus: { model.sessionsPerWeek = min(4, model.sessionsPerWeek + 1) })
            StepperRow(title: L("Süre", "Duration"), value: "\(model.weeks) \(L("hafta", "weeks"))",
                       onMinus: { model.weeks = max(4, model.weeks - 4) },
                       onPlus: { model.weeks = min(52, model.weeks + 4) })

            if isLoaded {
                Toggle(L("Ekipman sınırım var", "My equipment has a limit"), isOn: $limitEnabled.animation())
                    .tint(Theme.accent)
                if limitEnabled {
                    StepperRow(title: L("En ağır seçenek", "Heaviest option"), value: "\(limit.kgText) kg",
                               onMinus: { limit = max(model.startWeight, limit - stepSize) },
                               onPlus: { limit += stepSize })
                    Text(L("Örnek: 20 kg'lık dambıl setinde dambıl başına en fazla 10 kg.",
                           "Example: with a 20 kg dumbbell set, at most 10 kg per dumbbell."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .card()
    }

    private var stepSize: Double { max(0.5, selected?.exercise.weightStep ?? 1) }
}

private struct StepperRow: View {
    let title: String
    let value: String
    let onMinus: () -> Void
    let onPlus: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text(title).font(.subheadline)
            Spacer(minLength: 8)
            roundButton("minus", action: onMinus)
            Text(value)
                .font(.headline)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(minWidth: 76)
            roundButton("plus", action: onPlus)
        }
    }

    private func roundButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.headline.bold())
                .foregroundStyle(Theme.accent)
                .frame(width: 44, height: 44)
                .background(Theme.accent.opacity(0.14), in: Circle())
        }
        .buttonStyle(PressableStyle())
        .buttonRepeatBehavior(.enabled)
        .accessibilityLabel(icon == "plus" ? L("\(title) artır", "Increase \(title)") : L("\(title) azalt", "Decrease \(title)"))
    }
}
