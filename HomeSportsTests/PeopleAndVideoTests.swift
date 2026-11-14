import XCTest
import SwiftData
@testable import HomeSports

final class VideoCatalogTests: XCTestCase {
    func testEveryExerciseHasAVideo() {
        for exercise in ExerciseCatalog.all {
            let video = exercise.video
            XCTAssertNotNil(video, "\(exercise.id) için video yok")
            XCTAssertEqual(video?.id.count, 11, exercise.id)
            XCTAssertNotNil(video?.thumbnailURL, exercise.id)
        }
    }

    func testNoOrphanVideos() {
        for id in ExerciseVideos.byExerciseID.keys {
            XCTAssertNotNil(ExerciseCatalog.exercise(id: id), "\(id) katalogda yok")
        }
    }
}

final class BeginnerProgramTests: XCTestCase {
    func testBeginnerGetsNoAdvancedMovesWhenAlternativesExist() {
        let generator = ProgramGenerator()
        for days in 2...6 {
            let gym = ProgramRequest(location: .gym, equipment: [], level: .beginner, daysPerWeek: days,
                                     split: .recommended(daysPerWeek: days))
            let ids = generator.generate(gym).days.flatMap(\.exercises).map(\.exercise.id)
            XCTAssertTrue(Set(ids).isDisjoint(with: ExerciseCatalog.advancedIDs), "\(days) gün: \(ids)")
        }
    }

    func testAdvancedMoveIsStillUsedWhenItIsTheOnlyOption() {
        // Yalnızca barfiks barı: dikey çekiş için tek seçenek barfiks.
        let request = ProgramRequest(location: .home, equipment: [.pullUpBar], level: .beginner, daysPerWeek: 3, split: .fullBody)
        let ids = ProgramGenerator().generate(request).days.flatMap(\.exercises).map(\.exercise.id)
        XCTAssertTrue(ids.contains { ["pull_up", "chin_up"].contains($0) })
    }
}

@MainActor
final class PeopleTests: XCTestCase {
    private var container: ModelContainer!
    private var context: ModelContext { container.mainContext }

    override func setUp() async throws {
        container = try ModelContainer(
            for: UserProfile.self, WorkoutProgram.self, ProgramDay.self, PlannedExercise.self,
            WorkoutSession.self, LoggedExercise.self, LoggedSet.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        PeopleStore.shared.select(nil)
    }

    override func tearDown() async throws {
        PeopleStore.shared.select(nil)
        container = nil
    }

    private func create(_ name: String, mode: ProgramMode = .standard, person: UserProfile? = nil) throws -> UserProfile {
        let request = ProgramRequest(location: .home, equipment: [.dumbbells], level: .beginner, daysPerWeek: 3,
                                     split: .fullBody, mode: mode, trimester: .second, displayName: name)
        return try ProgramRepository.replaceProgram(with: ProgramGenerator().generate(request), request: request,
                                                    person: person, colorIndex: 0, in: context)
    }

    private var programs: [WorkoutProgram] { (try? context.fetch(FetchDescriptor<WorkoutProgram>())) ?? [] }

    func testEachPersonKeepsTheirOwnProgram() throws {
        let mehmet = try create("Mehmet")
        let ayse = try create("Ayşe", mode: .prenatal)

        XCTAssertEqual(programs.count, 2)
        XCTAssertEqual(PeopleStore.shared.activeID, ayse.uuid, "yeni kişi seçili olmalı")
        XCTAssertEqual(programs.owned(by: mehmet).first?.mode, .standard)
        XCTAssertEqual(programs.owned(by: ayse).first?.mode, .prenatal)

        // Mehmet'in programını değiştirmek Ayşe'ninkine dokunmaz.
        try create("Mehmet", person: mehmet)
        XCTAssertEqual(programs.count, 2)
        XCTAssertEqual(programs.owned(by: ayse).count, 1)
        XCTAssertEqual(programs.owned(by: mehmet).count, 1)
    }

    func testWorkoutHistoryAndPrefillAreSeparatedPerPerson() throws {
        let mehmet = try create("Mehmet")
        let ayse = try create("Ayşe")
        let service = WorkoutSessionService(context: context)

        // Mehmet ilk günü 20 kg ile bitirir.
        let mehmetDay = try XCTUnwrap(programs.owned(by: mehmet).first?.sortedDays.first)
        let session = service.start(day: mehmetDay)
        XCTAssertEqual(session.ownerID, mehmet.uuid)
        for set in session.exercises.flatMap(\.sets) {
            set.weight = 20
            set.isCompleted = true
        }
        session.finishedAt = .now
        try context.save()

        // Ayşe aynı günü başlatınca Mehmet'in ağırlıkları gelmez ve Mehmet'in yarım oturumu açılmaz.
        let ayseDay = try XCTUnwrap(programs.owned(by: ayse).first?.sortedDays.first)
        XCTAssertNil(service.unfinishedSession(owner: ayse.uuid))
        let ayseSession = service.start(day: ayseDay)
        XCTAssertTrue(ayseSession.exercises.allSatisfy { $0.previousSummary == nil })
        XCTAssertTrue(ayseSession.exercises.flatMap(\.sets).allSatisfy { $0.weight == 0 })

        // Mehmet tekrar başlatınca kendi ağırlığı gelir.
        let again = service.start(day: mehmetDay)
        XCTAssertTrue(again.exercises.flatMap(\.sets).allSatisfy { $0.weight == 20 })
    }

    func testDeletingAPersonRemovesOnlyTheirData() throws {
        let mehmet = try create("Mehmet")
        let ayse = try create("Ayşe")
        _ = WorkoutSessionService(context: context).start(day: try XCTUnwrap(programs.owned(by: ayse).first?.sortedDays.first))

        try ProgramRepository.delete(ayse, in: context)

        XCTAssertEqual(programs.count, 1)
        XCTAssertEqual(programs.first?.ownerID, mehmet.uuid)
        XCTAssertTrue(try context.fetch(FetchDescriptor<WorkoutSession>()).isEmpty)
        XCTAssertEqual(PeopleStore.shared.activeID, mehmet.uuid)
    }

    func testMigrationAssignsOrphansToFirstPerson() throws {
        let program = WorkoutProgram(name: "Eski", split: .fullBody)
        context.insert(program)
        let session = WorkoutSession(title: "Eski", programUUID: program.uuid, programDayOrder: 0)
        context.insert(session)
        try context.save()

        PeopleMigration.run(in: context)

        let profiles = try context.fetch(FetchDescriptor<UserProfile>())
        XCTAssertEqual(profiles.count, 1)
        XCTAssertEqual(program.ownerID, profiles.first?.uuid)
        XCTAssertEqual(session.ownerID, profiles.first?.uuid)
        XCTAssertFalse(profiles[0].displayName.isEmpty)
    }
}
