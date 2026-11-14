import SwiftUI
import SwiftData
import Charts

/// İlerleme sekmesi: haftalık hacim, kas dengesi, rekorlar ve ilerleme simülatörü.
struct InsightsView: View {
    @Query(
        filter: #Predicate<WorkoutSession> { $0.finishedAt != nil },
        sort: \WorkoutSession.startedAt,
        order: .reverse
    ) private var sessions: [WorkoutSession]
    @Query(sort: \WorkoutProgram.createdAt, order: .reverse) private var programs: [WorkoutProgram]

    var body: some View {
        let samples = ProgressAnalytics.samples(from: sessions)

        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    simulatorCard(samples)
                    volumeCard(ProgressAnalytics.weeklyVolume(samples))
                    muscleCard(ProgressAnalytics.muscleLoad(samples))
                    recordsCard(ProgressAnalytics.records(samples), samples: samples)
                }
                .padding()
            }
            .background(Theme.background)
            .navigationTitle(L("İlerleme", "Progress"))
        }
    }

    // MARK: Simülatör girişi

    private func simulatorCard(_ samples: [SetSample]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Eyebrow(text: L("İLERLEME SİMÜLATÖRÜ", "PROGRESSION SIMULATOR"))
            Text(L("12 hafta sonra nerede olursun?", "Where will you be in 12 weeks?"))
                .font(.title3.bold())
            Text(L("Programındaki bir hareketi seç; tekrar ve ağırlık artışını hafta hafta ileri saralım. Ekipmanının hangi hafta yetmeyeceğini de gösterir.",
                   "Pick an exercise from your program and fast-forward reps and weight week by week. It also shows the week your equipment runs out."))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            NavigationLink {
                ProgressionSimulatorView(candidates: SimulationCandidate.make(program: programs.first, samples: samples))
            } label: {
                Label(L("SİMÜLASYONU AÇ", "OPEN SIMULATION"), systemImage: "wand.and.stars")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .heroCard()
    }

    // MARK: Haftalık hacim

    private func volumeCard(_ points: [WeeklyVolumePoint]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("Haftalık Hacim", "Weekly Volume")).font(.headline)
            if points.allSatisfy({ $0.sets == 0 }) {
                emptyHint
            } else {
                Chart(points) { point in
                    BarMark(
                        x: .value("week", weekLabel(point.weekStart)),
                        y: .value("volume", point.volume)
                    )
                    .foregroundStyle(Theme.accentGradient)
                    .cornerRadius(6)
                }
                .frame(height: 180)
                Text(L("Son 8 hafta · kg × tekrar toplamı (yüksüz hareketler hacme girmez)",
                       "Last 8 weeks · total kg × reps (bodyweight exercises add no volume)"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .card()
    }

    private func weekLabel(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.defaultDigits).locale(L10n.locale))
    }

    private var emptyHint: some View {
        Text(L("İlk antrenmanını tamamlayınca burada grafik göreceksin.",
               "You'll see a chart here after your first completed workout."))
            .font(.subheadline)
            .foregroundStyle(.secondary)
    }

    // MARK: Kas dengesi

    private func muscleCard(_ loads: [MuscleLoad]) -> some View {
        let target = ProgressAnalytics.weeklySetTarget
        let scaleMax = max(target.upperBound, loads.map(\.sets).max() ?? 0)

        return VStack(alignment: .leading, spacing: 12) {
            Text(L("Bu Haftaki Kas Dengesi", "This Week's Muscle Balance")).font(.headline)
            ForEach(loads) { load in
                HStack(spacing: 10) {
                    Text(load.muscle.title)
                        .font(.subheadline)
                        .frame(width: 96, alignment: .leading)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Theme.inset)
                            Capsule()
                                .fill(color(for: load.sets, target: target))
                                .frame(width: load.sets > 0 ? max(6, proxy.size.width * load.sets / scaleMax) : 0)
                            // Haftalık alt hedef çizgisi
                            Rectangle()
                                .fill(Color.primary.opacity(0.45))
                                .frame(width: 2)
                                .offset(x: proxy.size.width * target.lowerBound / scaleMax)
                        }
                    }
                    .frame(height: 10)
                    Text(load.sets.kgText)
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .frame(width: 36, alignment: .trailing)
                }
            }
            Text(L("Çizgi: kas başına haftalık \(Int(target.lowerBound)) set alt hedefi. Yardımcı çalışan kas yarım set sayılır.",
                   "Line: the weekly minimum of \(Int(target.lowerBound)) sets per muscle. A muscle working as a helper counts as half a set."))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .card()
    }

    private func color(for sets: Double, target: ClosedRange<Double>) -> Color {
        if sets < target.lowerBound { return Theme.calm }
        return sets <= target.upperBound ? Theme.success : Theme.accent
    }

    // MARK: Rekorlar

    private func recordsCard(_ records: [ExerciseRecord], samples: [SetSample]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("Hareket Rekorları", "Exercise Records")).font(.headline)
            if records.isEmpty {
                emptyHint
            } else {
                ForEach(records) { record in
                    NavigationLink {
                        ExerciseProgressView(record: record, history: ProgressAnalytics.history(samples, exerciseID: record.exerciseID))
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(ExerciseCatalog.exercise(id: record.exerciseID)?.name ?? record.exerciseID)
                                    .font(.subheadline.weight(.semibold))
                                    .multilineTextAlignment(.leading)
                                Text(record.isBodyweight
                                     ? L("En iyi: \(record.bestReps) tekrar", "Best: \(record.bestReps) reps")
                                     : L("Tahmini 1TM: \(record.bestOneRepMax.rounded().kgText) kg",
                                         "Estimated 1RM: \(record.bestOneRepMax.rounded().kgText) kg"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer(minLength: 8)
                            if !record.isBodyweight {
                                Text("\(record.bestWeight.kgText) kg × \(record.bestReps)")
                                    .font(.subheadline)
                                    .monospacedDigit()
                            }
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.tertiary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if record.id != records.last?.id { Divider() }
                }
            }
        }
        .card()
    }
}

/// Tek hareketin seyri: tahmini 1TM grafiği ve hedef tekrarlar için yük tablosu.
struct ExerciseProgressView: View {
    let record: ExerciseRecord
    let history: [ExerciseHistoryPoint]

    private var name: String { ExerciseCatalog.exercise(id: record.exerciseID)?.name ?? record.exerciseID }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                HStack {
                    if record.isBodyweight {
                        StatView(value: "\(record.bestReps)", label: L("En iyi tekrar", "Best reps"))
                    } else {
                        StatView(value: record.bestOneRepMax.rounded().kgText, label: L("Tahmini 1TM (kg)", "Est. 1RM (kg)"))
                        StatView(value: "\(record.bestWeight.kgText)×\(record.bestReps)", label: L("En ağır set", "Heaviest set"))
                    }
                    StatView(value: "\(record.sessionCount)", label: L("Antrenman", "Workouts"))
                }
                .card()

                VStack(alignment: .leading, spacing: 12) {
                    Text(record.isBodyweight ? L("En İyi Set (tekrar)", "Best Set (reps)") : L("Tahmini 1TM Seyri", "Estimated 1RM Trend"))
                        .font(.headline)
                    Chart(history) { point in
                        let value = record.isBodyweight ? Double(point.topReps) : point.oneRepMax
                        LineMark(x: .value("date", point.date), y: .value("value", value))
                            .foregroundStyle(Theme.accent)
                            .interpolationMethod(.monotone)
                        PointMark(x: .value("date", point.date), y: .value("value", value))
                            .foregroundStyle(Theme.accentSecondary)
                    }
                    .chartYScale(domain: .automatic(includesZero: false))
                    .frame(height: 200)
                }
                .card()

                if !record.isBodyweight {
                    loadTable
                }
            }
            .padding()
        }
        .background(Theme.background)
        .navigationTitle(name)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// 1TM'den geriye doğru: hedef tekrar sayısı için yaklaşık yük.
    private var loadTable: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L("Hedef Tekrara Göre Yük", "Load by Target Reps")).font(.headline)
            ForEach([5, 8, 10, 12, 15], id: \.self) { reps in
                HStack {
                    Text("\(reps) \(L("tekrar", "reps"))")
                    Spacer()
                    Text("≈ \((record.bestOneRepMax / (1 + Double(reps) / 30)).rounded().kgText) kg")
                        .fontWeight(.semibold)
                        .monospacedDigit()
                }
                .font(.subheadline)
            }
            Text(L("Kayıtlı setlerinden otomatik hesaplanır (Epley formülü); ayrıca 1TM testi yapman gerekmez.",
                   "Calculated automatically from your logged sets (Epley formula); no separate 1RM test needed."))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .card()
    }
}
