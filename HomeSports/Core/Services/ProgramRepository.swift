import Foundation
import SwiftData

/// Blueprint -> SwiftData dönüşümü. Her kişinin tek bir programı vardır; yeni program yalnızca
/// o kişinin eski programının yerini alır. Geçmiş antrenmanlar programa UUID ile gevşek bağlıdır, silinmez.
@MainActor
enum ProgramRepository {
    /// `person` nil ise yeni kişi oluşturulur. Kaydedilen kişi seçili kişi olur.
    @discardableResult
    static func replaceProgram(
        with blueprint: ProgramBlueprint,
        request: ProgramRequest,
        person: UserProfile?,
        colorIndex: Int,
        in context: ModelContext
    ) throws -> UserProfile {
        let profile: UserProfile
        if let person {
            profile = person
        } else {
            profile = UserProfile(
                location: request.location, equipment: request.equipment,
                level: request.level, daysPerWeek: request.daysPerWeek
            )
            context.insert(profile)
        }
        profile.location = request.location
        profile.equipment = request.equipment
        profile.level = request.level
        profile.daysPerWeek = request.daysPerWeek
        profile.mode = request.mode
        profile.dueDate = request.mode == .prenatal ? request.dueDate : nil
        profile.displayName = request.displayName
        profile.colorIndex = colorIndex
        profile.updatedAt = .now

        for old in try context.fetch(FetchDescriptor<WorkoutProgram>()) where old.ownerID == profile.uuid {
            context.delete(old)
        }

        let program = WorkoutProgram(name: blueprint.name, split: blueprint.split)
        program.modeRaw = blueprint.mode.rawValue
        program.trimesterRaw = blueprint.mode == .prenatal ? blueprint.trimester.rawValue : 0
        program.ownerID = profile.uuid
        context.insert(program)

        for (dayIndex, dayBlueprint) in blueprint.days.enumerated() {
            let day = ProgramDay(
                title: dayBlueprint.title, focus: dayBlueprint.focus, order: dayIndex,
                templateKey: dayBlueprint.kind.rawValue
            )
            context.insert(day)
            day.program = program

            for (exerciseIndex, item) in dayBlueprint.exercises.enumerated() {
                let planned = PlannedExercise(
                    exerciseID: item.exercise.id, order: exerciseIndex, targetSets: item.sets,
                    repsMin: item.repsMin, repsMax: item.repsMax, restSeconds: item.restSeconds
                )
                context.insert(planned)
                planned.day = day
            }
        }

        try context.save()
        PeopleStore.shared.select(profile.uuid)
        return profile
    }

    /// Kişiyi programı ve tüm antrenman geçmişiyle birlikte siler.
    static func delete(_ person: UserProfile, in context: ModelContext) throws {
        let id = person.uuid
        for program in try context.fetch(FetchDescriptor<WorkoutProgram>()) where program.ownerID == id {
            context.delete(program)
        }
        for session in try context.fetch(FetchDescriptor<WorkoutSession>()) where session.ownerID == id {
            context.delete(session)
        }
        context.delete(person)
        try context.save()
        let remaining = try context.fetch(FetchDescriptor<UserProfile>())
        PeopleStore.shared.select(remaining.byCreation.first?.uuid)
    }
}
