import XCTest
@testable import HomeSports

final class PrenatalProgramTests: XCTestCase {
    private let generator = ProgramGenerator()

    override func tearDown() {
        LanguageStore.shared.select(.tr)
        super.tearDown()
    }

    private func request(
        location: TrainingLocation = .home,
        equipment: Set<Equipment> = [],
        level: ExperienceLevel = .beginner,
        days: Int = 3,
        trimester: Trimester
    ) -> ProgramRequest {
        ProgramRequest(location: location, equipment: equipment, level: level, daysPerWeek: days,
                       split: .fullBody, mode: .prenatal, trimester: trimester)
    }

    private func exercises(_ blueprint: ProgramBlueprint) -> [Exercise] {
        blueprint.days.flatMap(\.exercises).map(\.exercise)
    }

    func testPrenatalProgramOnlyUsesExercisesSafeForTheTrimester() {
        let setups: [(TrainingLocation, Set<Equipment>)] = [
            (.home, []), (.home, [.pilatesBall]), (.home, [.pilatesBall, .resistanceBand, .dumbbells, .inclineBench]), (.gym, [])
        ]
        for trimester in Trimester.allCases {
            for (location, equipment) in setups {
                let req = request(location: location, equipment: equipment, level: .intermediate, days: 5, trimester: trimester)
                let blueprint = generator.generate(req)
                XCTAssertEqual(blueprint.days.count, 5)
                for exercise in exercises(blueprint) {
                    XCTAssertTrue(exercise.trimesters.contains(trimester), "\(exercise.id) \(trimester) için güvenli değil")
                    XCTAssertTrue(exercise.equipment.isSubset(of: req.effectiveEquipment), exercise.id)
                }
            }
        }
    }

    func testNoSupineExerciseAfterFirstTrimester() {
        for trimester in [Trimester.second, .third] {
            let ids = exercises(generator.generate(request(location: .gym, days: 5, trimester: trimester))).map(\.id)
            XCTAssertFalse(ids.contains("pn_glute_bridge"))
        }
    }

    func testBodyweightOnlyPrenatalProgramIsComplete() {
        for trimester in Trimester.allCases {
            let blueprint = generator.generate(request(days: 3, trimester: trimester))
            XCTAssertTrue(blueprint.unfilledPatterns.isEmpty)
            for day in blueprint.days {
                XCTAssertGreaterThanOrEqual(day.exercises.count, 6, "\(trimester) \(day.kind)")
                XCTAssertEqual(day.exercises.last?.exercise.pattern, .pelvicFloor, "her gün pelvik taban ile bitmeli")
                let ids = day.exercises.map(\.exercise.id)
                XCTAssertEqual(ids.count, Set(ids).count)
            }
        }
    }

    func testOwnedExerciseBallIsUsed() {
        let ids = Set(exercises(generator.generate(request(equipment: [.pilatesBall], trimester: .third))).map(\.id))
        XCTAssertTrue(ids.contains("pn_ball_wall_squat"))
        XCTAssertTrue(ids.contains("pn_ball_pelvic_tilt"))
        XCTAssertTrue(ids.contains("pn_ball_pelvic_floor"))
    }

    func testStandardProgramNeverContainsPrenatalExercises() {
        for split in SplitType.allCases {
            let req = ProgramRequest(location: .gym, equipment: [], level: .advanced, daysPerWeek: 6, split: split)
            XCTAssertTrue(exercises(generator.generate(req)).allSatisfy { !$0.isPrenatal }, "\(split)")
        }
    }

    func testVolumeIsReducedInThirdTrimesterAndForBeginners() {
        func strengthSets(level: ExperienceLevel, trimester: Trimester) -> [Int] {
            generator.generate(request(equipment: [.pilatesBall], level: level, trimester: trimester))
                .days.flatMap(\.exercises)
                .filter { $0.exercise.pattern == .squat }
                .map(\.sets)
        }
        XCTAssertEqual(Set(strengthSets(level: .intermediate, trimester: .second)), [3])
        XCTAssertEqual(Set(strengthSets(level: .intermediate, trimester: .third)), [2])
        XCTAssertEqual(Set(strengthSets(level: .beginner, trimester: .first)), [2])
    }

    func testPrenatalProgramNameFollowsLanguage() {
        let blueprint = generator.generate(request(days: 3, trimester: .second))
        LanguageStore.shared.select(.tr)
        XCTAssertEqual(blueprint.name, "Hamilelik · 2. Trimester · 3 gün")
        XCTAssertEqual(blueprint.days.first?.title, "Güç A")
        LanguageStore.shared.select(.en)
        XCTAssertEqual(blueprint.name, "Pregnancy · Trimester 2 · 3 days")
        XCTAssertEqual(blueprint.days.first?.title, "Strength A")
    }

    func testPrenatalCatalogShape() {
        XCTAssertFalse(PrenatalCatalog.exercises.isEmpty)
        for exercise in PrenatalCatalog.exercises {
            XCTAssertTrue(exercise.id.hasPrefix("pn_"), exercise.id)
            XCTAssertTrue(exercise.isPrenatal, exercise.id)
            XCTAssertNotNil(ExerciseCatalog.exercise(id: exercise.id), exercise.id)
            // Ağır serbest ağırlık ve barfiks hamilelik kataloğunda yer almaz.
            XCTAssertTrue(exercise.equipment.isDisjoint(with: [.barbell, .squatRack, .pullUpBar]), exercise.id)
        }
        XCTAssertTrue(ExerciseCatalog.general.allSatisfy { !$0.isPrenatal })
    }
}

final class PregnancyCalendarTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private var now: Date { calendar.date(from: DateComponents(year: 2026, month: 11, day: 14, hour: 12))! }

    func testTrimesterBoundaries() {
        XCTAssertEqual(Trimester(week: 4), .first)
        XCTAssertEqual(Trimester(week: 13), .first)
        XCTAssertEqual(Trimester(week: 14), .second)
        XCTAssertEqual(Trimester(week: 27), .second)
        XCTAssertEqual(Trimester(week: 28), .third)
        XCTAssertEqual(Trimester(week: 41), .third)
    }

    func testWeekAndDueDateRoundTrip() {
        for week in PregnancyCalendar.weekRange {
            let due = PregnancyCalendar.dueDate(week: week, now: now, calendar: calendar)
            XCTAssertEqual(PregnancyCalendar.week(dueDate: due, now: now, calendar: calendar), week)
        }
    }

    func testWeekAdvancesWithTime() {
        let due = PregnancyCalendar.dueDate(week: 24, now: now, calendar: calendar)
        let tenDaysLater = calendar.date(byAdding: .day, value: 10, to: now)!
        XCTAssertEqual(PregnancyCalendar.gestationalDays(dueDate: due, now: tenDaysLater, calendar: calendar), 24 * 7 + 10)
        XCTAssertEqual(PregnancyCalendar.week(dueDate: due, now: tenDaysLater, calendar: calendar), 25)

        let fiveWeeksLater = calendar.date(byAdding: .day, value: 35, to: now)!
        XCTAssertEqual(Trimester(week: PregnancyCalendar.week(dueDate: due, now: fiveWeeksLater, calendar: calendar)), .third)
    }

    func testGestationalDaysAreClamped() {
        let farFuture = calendar.date(byAdding: .day, value: 400, to: now)!
        XCTAssertEqual(PregnancyCalendar.gestationalDays(dueDate: farFuture, now: now, calendar: calendar), 0)
        let longPast = calendar.date(byAdding: .day, value: -100, to: now)!
        XCTAssertEqual(PregnancyCalendar.gestationalDays(dueDate: longPast, now: now, calendar: calendar), 294)
    }
}
