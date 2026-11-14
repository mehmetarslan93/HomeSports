import XCTest
@testable import HomeSports

final class LocalizationTests: XCTestCase {
    override func tearDown() {
        LanguageStore.shared.select(.tr)
        super.tearDown()
    }

    func testEveryExerciseHasEnglishTranslationWithMatchingShape() {
        for exercise in ExerciseCatalog.all {
            guard let english = ExerciseTranslations.english[exercise.id] else {
                XCTFail("\(exercise.id) için İngilizce çeviri yok")
                continue
            }
            XCTAssertFalse(english.name.isEmpty, exercise.id)
            XCTAssertEqual(english.steps.count, exercise.baseSteps.count, "\(exercise.id) adım sayısı")
            XCTAssertEqual(english.tips.count, exercise.baseTips.count, "\(exercise.id) ipucu sayısı")
        }
    }

    func testNoOrphanTranslations() {
        for id in ExerciseTranslations.english.keys {
            XCTAssertNotNil(ExerciseCatalog.exercise(id: id), "\(id) katalogda yok")
        }
    }

    func testExerciseContentSwitchesWithLanguage() throws {
        let pushUp = try XCTUnwrap(ExerciseCatalog.exercise(id: "push_up"))
        LanguageStore.shared.select(.tr)
        XCTAssertEqual(pushUp.name, "Şınav")
        XCTAssertEqual(L("Evde", "At Home"), "Evde")
        LanguageStore.shared.select(.en)
        XCTAssertEqual(pushUp.name, "Push-up")
        XCTAssertEqual(pushUp.steps.count, pushUp.baseSteps.count)
        XCTAssertEqual(L("Evde", "At Home"), "At Home")
        XCTAssertEqual(MuscleGroup.chest.title, "Chest")
    }
}

final class SimulationTests: XCTestCase {
    func testEverySimulationHasCompletePosesInsideCanvas() {
        for kind in SimulationKind.allCases {
            let data = kind.data
            XCTAssertEqual(data.stretched.count, SimulationJoint.allCases.count, kind.rawValue)
            XCTAssertEqual(data.contracted.count, SimulationJoint.allCases.count, kind.rawValue)
            XCTAssertNotEqual(data.stretched, data.contracted, "\(kind.rawValue) hareket etmiyor")
            for point in data.stretched + data.contracted {
                XCTAssertTrue((0...1).contains(point.x) && (0...1).contains(point.y), "\(kind.rawValue) tuval dışında")
            }
        }
    }

    func testPoseInterpolationHitsBothEnds() {
        let data = SimulationKind.squat.data
        XCTAssertEqual(data.pose(at: 0), data.stretched)
        XCTAssertEqual(data.pose(at: 1), data.contracted)
    }

    func testTempoPhases() {
        let tempo = SimulationTempo(concentric: 1, squeeze: 1, eccentric: 2, rest: 1)
        XCTAssertEqual(tempo.state(at: 0).progress, 0, accuracy: 0.001)
        XCTAssertEqual(tempo.state(at: 0.5).phase, .concentric)
        XCTAssertEqual(tempo.state(at: 1.5).phase, .squeeze)
        XCTAssertEqual(tempo.state(at: 1.5).progress, 1, accuracy: 0.001)
        XCTAssertEqual(tempo.state(at: 3).phase, .eccentric)
        XCTAssertEqual(tempo.state(at: 3).progress, 0.5, accuracy: 0.001)
        XCTAssertEqual(tempo.state(at: 4.5).phase, .rest)
        XCTAssertEqual(tempo.state(at: 5.5).phase, .concentric, "döngü başa sarmalı")
    }

    func testBodyweightExercisesGetNoProp() throws {
        XCTAssertEqual(try XCTUnwrap(ExerciseCatalog.exercise(id: "push_up")).simulationProp, SimulationProp.none)
        XCTAssertEqual(try XCTUnwrap(ExerciseCatalog.exercise(id: "db_curl")).simulationProp, .dumbbells)
        XCTAssertEqual(try XCTUnwrap(ExerciseCatalog.exercise(id: "bb_back_squat")).simulationProp, .barbell)
    }
}

final class ProgressAnalyticsTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = 2
        return calendar
    }()

    /// 2026-11-11 Çarşamba 12:00 UTC
    private var now: Date { calendar.date(from: DateComponents(year: 2026, month: 11, day: 11, hour: 12))! }

    private func day(_ offset: Int) -> Date { calendar.date(byAdding: .day, value: offset, to: now)! }

    func testEpleyOneRepMax() {
        XCTAssertEqual(ProgressAnalytics.estimatedOneRepMax(weight: 100, reps: 1), 100)
        XCTAssertEqual(ProgressAnalytics.estimatedOneRepMax(weight: 60, reps: 10), 80, accuracy: 0.001)
        XCTAssertEqual(ProgressAnalytics.estimatedOneRepMax(weight: 0, reps: 12), 0)
    }

    func testWeeklyVolumeBucketsIncludeEmptyWeeks() {
        let samples = [
            SetSample(exerciseID: "db_curl", date: day(0), weight: 10, reps: 10),
            SetSample(exerciseID: "db_curl", date: day(-1), weight: 10, reps: 12),
            SetSample(exerciseID: "db_curl", date: day(-14), weight: 8, reps: 10)
        ]
        let weeks = ProgressAnalytics.weeklyVolume(samples, weeks: 4, now: now, calendar: calendar)
        XCTAssertEqual(weeks.map(\.volume), [0, 80, 0, 220])
        XCTAssertEqual(weeks.map(\.sets), [0, 1, 0, 2])
    }

    func testMuscleLoadCountsSecondaryAsHalf() {
        // Şınav: ana kas göğüs; yardımcı triceps, omuz, karın
        let samples = (0..<4).map { _ in SetSample(exerciseID: "push_up", date: day(0), weight: 0, reps: 12) }
            + [SetSample(exerciseID: "push_up", date: day(-10), weight: 0, reps: 12)]
        let load = ProgressAnalytics.muscleLoad(samples, now: now, calendar: calendar)
        XCTAssertEqual(load.count, MuscleGroup.allCases.count)
        XCTAssertEqual(load.first { $0.muscle == .chest }?.sets, 4)
        XCTAssertEqual(load.first { $0.muscle == .triceps }?.sets, 2)
        XCTAssertEqual(load.first { $0.muscle == .quads }?.sets, 0)
    }

    func testRecordsAndHistory() {
        let samples = [
            SetSample(exerciseID: "db_curl", date: day(-7), weight: 8, reps: 12),
            SetSample(exerciseID: "db_curl", date: day(0), weight: 10, reps: 8),
            SetSample(exerciseID: "db_curl", date: day(0), weight: 10, reps: 10),
            SetSample(exerciseID: "push_up", date: day(-1), weight: 0, reps: 20)
        ]
        let records = ProgressAnalytics.records(samples, calendar: calendar)
        XCTAssertEqual(records.map(\.exerciseID), ["db_curl", "push_up"])
        XCTAssertEqual(records[0].bestWeight, 10)
        XCTAssertEqual(records[0].bestReps, 10)
        XCTAssertEqual(records[0].sessionCount, 2)
        XCTAssertEqual(records[0].bestOneRepMax, 10 * (1 + 10.0 / 30), accuracy: 0.001)
        XCTAssertTrue(records[1].isBodyweight)
        XCTAssertEqual(records[1].bestReps, 20)

        let history = ProgressAnalytics.history(samples, exerciseID: "db_curl")
        XCTAssertEqual(history.map(\.topWeight), [8, 10])
        XCTAssertEqual(history.last?.topReps, 10)
        XCTAssertEqual(history.last?.volume, 180)
    }

    func testWeekStreak() {
        XCTAssertEqual(ProgressAnalytics.weekStreak(dates: [], now: now, calendar: calendar), 0)
        XCTAssertEqual(ProgressAnalytics.weekStreak(dates: [day(0), day(-7), day(-14)], now: now, calendar: calendar), 3)
        // Bu hafta henüz antrenman yok: seri geçen haftadan sayılır
        XCTAssertEqual(ProgressAnalytics.weekStreak(dates: [day(-7), day(-14)], now: now, calendar: calendar), 2)
        // Arada boş hafta varsa seri kırılır
        XCTAssertEqual(ProgressAnalytics.weekStreak(dates: [day(0), day(-14)], now: now, calendar: calendar), 1)
        XCTAssertEqual(ProgressAnalytics.weekStreak(dates: [day(-21)], now: now, calendar: calendar), 0)
    }
}

final class ProgressionSimulatorTests: XCTestCase {
    private func simulator(
        start: Double = 10, step: Double = 2, max: Double? = nil, sets: Int = 3,
        sessions: Int = 1, weeks: Int = 12, pace: ProgressionSimulator.Pace = .optimistic
    ) -> ProgressionSimulator {
        ProgressionSimulator(startWeight: start, weightStep: step, maxWeight: max, sets: sets, repsMin: 8, repsMax: 10,
                             sessionsPerWeek: sessions, weeks: weeks, pace: pace)
    }

    func testDoubleProgressionRaisesWeightAfterTopOfRange() {
        // İyimser hız: her antrenman her sete +1. 8→9→10, sonraki antrenman ağırlık artar ve 8'e döner.
        let points = simulator(weeks: 6).run().points
        XCTAssertEqual(points.count, 7)
        XCTAssertEqual(points[0].reps, [8, 8, 8])
        XCTAssertEqual(points[2].reps, [10, 10, 10])
        XCTAssertEqual(points[2].weight, 10)
        XCTAssertEqual(points[3].weight, 12)
        XCTAssertEqual(points[3].reps, [8, 8, 8])
        XCTAssertEqual(points[6].weight, 14)
    }

    func testWeightNeverExceedsEquipmentLimitAndReportsStall() {
        let result = simulator(max: 12, weeks: 12).run()
        XCTAssertTrue(result.points.allSatisfy { $0.weight <= 12 })
        XCTAssertEqual(result.points.last?.reps, [10, 10, 10])
        // 12 kg'a 3. haftada çıkılır, 5. haftada tekrarlar dolar, 6. haftada artış yapılamaz.
        XCTAssertEqual(result.stallWeek, 6)
    }

    func testNoStallWithoutLimit() {
        XCTAssertNil(simulator(weeks: 24).run().stallWeek)
    }

    func testBodyweightOnlyGainsReps() {
        let result = simulator(start: 0, step: 0, weeks: 8).run()
        XCTAssertTrue(result.points.allSatisfy { $0.weight == 0 })
        XCTAssertEqual(result.points.last?.reps, [10, 10, 10])
        XCTAssertNotNil(result.stallWeek)
    }

    func testPaceOrdering() {
        func finalOneRepMax(_ pace: ProgressionSimulator.Pace) -> Double {
            simulator(sessions: 2, pace: pace).run().points.last?.topSetOneRepMax ?? 0
        }
        XCTAssertLessThanOrEqual(finalOneRepMax(.conservative), finalOneRepMax(.realistic))
        XCTAssertLessThanOrEqual(finalOneRepMax(.realistic), finalOneRepMax(.optimistic))
        XCTAssertLessThan(finalOneRepMax(.conservative), finalOneRepMax(.optimistic))
    }

    func testRepsNeverLeaveRange() {
        for pace in ProgressionSimulator.Pace.allCases {
            let points = simulator(sets: 4, sessions: 3, weeks: 20, pace: pace).run().points
            XCTAssertTrue(points.allSatisfy { $0.reps.allSatisfy { (8...10).contains($0) } }, pace.rawValue)
        }
    }
}
