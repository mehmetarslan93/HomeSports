import XCTest
@testable import HomeSports

final class ProgramGeneratorTests: XCTestCase {
    private let generator = ProgramGenerator()

    private func request(
        location: TrainingLocation = .home,
        equipment: Set<Equipment> = [],
        level: ExperienceLevel = .intermediate,
        days: Int = 3,
        split: SplitType = .fullBody
    ) -> ProgramRequest {
        ProgramRequest(location: location, equipment: equipment, level: level, daysPerWeek: days, split: split)
    }

    func testCatalogIDsAreUnique() {
        let ids = ExerciseCatalog.all.map(\.id)
        XCTAssertEqual(ids.count, Set(ids).count)
    }

    func testBodyweightOnlyProgramUsesNoEquipment() {
        for split in SplitType.allCases {
            let blueprint = generator.generate(request(days: 6, split: split))
            let exercises = blueprint.days.flatMap(\.exercises).map(\.exercise)
            XCTAssertFalse(exercises.isEmpty)
            XCTAssertTrue(exercises.allSatisfy(\.equipment.isEmpty), "\(split) ekipmanlı hareket içeriyor")
        }
    }

    func testProgramNeverExceedsOwnedEquipment() {
        // Kullanıcının gerçek kurulumu: dambıl + ayarlanabilir sehpa + barfiks barı.
        let req = request(equipment: [.dumbbells, .inclineBench, .pullUpBar], level: .advanced, days: 6, split: .pushPullLegs)
        let blueprint = generator.generate(req)
        for item in blueprint.days.flatMap(\.exercises) {
            XCTAssertTrue(item.exercise.equipment.isSubset(of: req.effectiveEquipment), item.exercise.id)
        }
        XCTAssertTrue(blueprint.unfilledPatterns.isEmpty)
    }

    func testDayCountMatchesRequest() {
        for days in 2...6 {
            XCTAssertEqual(generator.generate(request(days: days)).days.count, days)
        }
    }

    func testNoDuplicateExerciseWithinADay() {
        for split in SplitType.allCases {
            let blueprint = generator.generate(request(equipment: [.dumbbells, .bench], level: .advanced, days: 6, split: split))
            for day in blueprint.days {
                let ids = day.exercises.map(\.exercise.id)
                XCTAssertEqual(ids.count, Set(ids).count, "\(day.title) içinde tekrar eden hareket var")
            }
        }
    }

    func testGymUsesBarbellForMainLifts() {
        let blueprint = generator.generate(request(location: .gym, days: 3))
        let ids = Set(blueprint.days.flatMap(\.exercises).map(\.exercise.id))
        XCTAssertTrue(ids.contains("bb_back_squat"))
        XCTAssertTrue(ids.contains("bb_bench_press"))
    }

    func testGenerationIsDeterministic() {
        let req = request(equipment: [.dumbbells, .pullUpBar], days: 4, split: .upperLower)
        XCTAssertEqual(generator.generate(req), generator.generate(req))
    }

    func testProgramNameFollowsSelectedLanguage() {
        let blueprint = generator.generate(request(days: 4, split: .upperLower))
        LanguageStore.shared.select(.tr)
        XCTAssertEqual(blueprint.name, "Üst / Alt Vücut · 4 gün")
        XCTAssertEqual(blueprint.days.first?.title, "Üst Vücut A")
        LanguageStore.shared.select(.en)
        XCTAssertEqual(blueprint.name, "Upper / Lower · 4 days")
        XCTAssertEqual(blueprint.days.first?.title, "Upper Body A")
    }

    func testRecommendedSplit() {
        XCTAssertEqual(SplitType.recommended(daysPerWeek: 3), .fullBody)
        XCTAssertEqual(SplitType.recommended(daysPerWeek: 4), .upperLower)
        XCTAssertEqual(SplitType.recommended(daysPerWeek: 6), .pushPullLegs)
    }
}
