import Foundation

/// Tamamlanmış tek bir setin SwiftData'dan bağımsız kopyası (analizler saf ve test edilebilir kalsın diye).
struct SetSample: Equatable {
    let exerciseID: String
    let date: Date
    let weight: Double
    let reps: Int

    var volume: Double { weight * Double(reps) }
    var estimatedOneRepMax: Double { ProgressAnalytics.estimatedOneRepMax(weight: weight, reps: reps) }
}

struct WeeklyVolumePoint: Identifiable, Equatable {
    let weekStart: Date
    let volume: Double
    let sets: Int
    var id: Date { weekStart }
}

struct MuscleLoad: Identifiable, Equatable {
    let muscle: MuscleGroup
    /// Ana kas 1 set, yardımcı kas 0.5 set sayılır.
    let sets: Double
    var id: String { muscle.rawValue }
}

struct ExerciseRecord: Identifiable, Equatable {
    let exerciseID: String
    /// En iyi tahmini 1 tekrar maksimumu (yüksüz hareketlerde 0).
    let bestOneRepMax: Double
    let bestWeight: Double
    /// En ağır sette (yüksüz hareketlerde tüm setlerde) yapılan en yüksek tekrar.
    let bestReps: Int
    let sessionCount: Int
    let lastDate: Date
    var id: String { exerciseID }
    var isBodyweight: Bool { bestWeight <= 0 }
}

struct ExerciseHistoryPoint: Identifiable, Equatable {
    let date: Date
    let oneRepMax: Double
    let topWeight: Double
    let topReps: Int
    let volume: Double
    var id: Date { date }
}

enum ProgressAnalytics {
    /// Haftalık set hedef bandı (kas grubu başına). Hipertrofi için yaygın kabul gören aralığın alt ucu.
    static let weeklySetTarget: ClosedRange<Double> = 10...20

    /// Epley formülü. Tek tekrarda ağırlığın kendisidir.
    static func estimatedOneRepMax(weight: Double, reps: Int) -> Double {
        guard weight > 0, reps > 0 else { return 0 }
        return reps == 1 ? weight : weight * (1 + Double(reps) / 30)
    }

    static func samples(from sessions: [WorkoutSession]) -> [SetSample] {
        sessions.filter(\.isFinished).flatMap { session in
            session.exercises.flatMap { exercise in
                exercise.completedSets.map {
                    SetSample(exerciseID: exercise.exerciseID, date: session.startedAt, weight: $0.weight, reps: $0.reps)
                }
            }
        }
    }

    /// Son `weeks` haftanın (içinde bulunulan hafta dahil) hacmi; antrenmansız haftalar 0 olarak yer alır.
    static func weeklyVolume(
        _ samples: [SetSample], weeks: Int = 8, now: Date = .now, calendar: Calendar = .current
    ) -> [WeeklyVolumePoint] {
        guard let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return [] }
        return (0..<weeks).reversed().compactMap { offset in
            guard let start = calendar.date(byAdding: .weekOfYear, value: -offset, to: thisWeek),
                  let end = calendar.date(byAdding: .weekOfYear, value: 1, to: start) else { return nil }
            let inWeek = samples.filter { $0.date >= start && $0.date < end }
            return WeeklyVolumePoint(weekStart: start, volume: inWeek.reduce(0) { $0 + $1.volume }, sets: inWeek.count)
        }
    }

    /// İçinde bulunulan haftada kas grubu başına set sayısı (tüm kas grupları, hiç çalışmayanlar 0).
    static func muscleLoad(
        _ samples: [SetSample], now: Date = .now, calendar: Calendar = .current,
        catalog: [String: Exercise] = ExerciseCatalog.byID
    ) -> [MuscleLoad] {
        var totals: [MuscleGroup: Double] = [:]
        if let week = calendar.dateInterval(of: .weekOfYear, for: now) {
            for sample in samples where week.contains(sample.date) {
                guard let exercise = catalog[sample.exerciseID] else { continue }
                totals[exercise.primaryMuscle, default: 0] += 1
                for muscle in exercise.secondaryMuscles {
                    totals[muscle, default: 0] += 0.5
                }
            }
        }
        return MuscleGroup.allCases.map { MuscleLoad(muscle: $0, sets: totals[$0] ?? 0) }
    }

    /// Hareket başına rekorlar; en son yapılan hareket en üstte.
    static func records(_ samples: [SetSample], calendar: Calendar = .current) -> [ExerciseRecord] {
        Dictionary(grouping: samples, by: \.exerciseID).compactMap { entry -> ExerciseRecord? in
            let id = entry.key, sets = entry.value
            guard let lastDate = sets.map(\.date).max() else { return nil }
            let bestWeight = sets.map(\.weight).max() ?? 0
            let heaviest = sets.filter { $0.weight == bestWeight }
            return ExerciseRecord(
                exerciseID: id,
                bestOneRepMax: sets.map(\.estimatedOneRepMax).max() ?? 0,
                bestWeight: bestWeight,
                bestReps: heaviest.map(\.reps).max() ?? 0,
                sessionCount: Set(sets.map { calendar.startOfDay(for: $0.date) }).count,
                lastDate: lastDate
            )
        }
        .sorted { $0.lastDate != $1.lastDate ? $0.lastDate > $1.lastDate : $0.exerciseID < $1.exerciseID }
    }

    /// Bir hareketin antrenman bazında seyri (eskiden yeniye).
    static func history(_ samples: [SetSample], exerciseID: String) -> [ExerciseHistoryPoint] {
        Dictionary(grouping: samples.filter { $0.exerciseID == exerciseID }, by: \.date)
            .compactMap { entry -> ExerciseHistoryPoint? in
                let date = entry.key, sets = entry.value
                guard let top = sets.max(by: { ($0.weight, $0.reps) < ($1.weight, $1.reps) }) else { return nil }
                return ExerciseHistoryPoint(
                    date: date,
                    oneRepMax: sets.map(\.estimatedOneRepMax).max() ?? 0,
                    topWeight: top.weight,
                    topReps: top.reps,
                    volume: sets.reduce(0) { $0 + $1.volume }
                )
            }
            .sorted { $0.date < $1.date }
    }

    /// Bu hafta dahil geriye doğru, en az bir antrenman yapılan kesintisiz hafta sayısı.
    /// Bu hafta henüz antrenman yoksa seri geçen haftadan sayılır (hafta bitmeden seri bozulmuş görünmesin).
    static func weekStreak(dates: [Date], now: Date = .now, calendar: Calendar = .current) -> Int {
        guard let thisWeek = calendar.dateInterval(of: .weekOfYear, for: now)?.start else { return 0 }
        let activeWeeks = Set(dates.compactMap { calendar.dateInterval(of: .weekOfYear, for: $0)?.start })

        var cursor = thisWeek
        if !activeWeeks.contains(cursor) {
            guard let previous = calendar.date(byAdding: .weekOfYear, value: -1, to: cursor) else { return 0 }
            cursor = previous
        }
        var streak = 0
        while activeWeeks.contains(cursor) {
            streak += 1
            guard let previous = calendar.date(byAdding: .weekOfYear, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }
}
