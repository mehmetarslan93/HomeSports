import Foundation
import SwiftData

/// Blueprint -> SwiftData dönüşümü. Uygulamada aynı anda tek program tutulur;
/// geçmiş antrenmanlar programa UUID ile gevşek bağlı olduğu için eski programı silmek geçmişi etkilemez.
@MainActor
enum ProgramRepository {
    @discardableResult
    static func replaceProgram(
        with blueprint: ProgramBlueprint,
        request: ProgramRequest,
        in context: ModelContext
    ) throws -> WorkoutProgram {
        for old in try context.fetch(FetchDescriptor<WorkoutProgram>()) {
            context.delete(old)
        }

        let program = WorkoutProgram(name: blueprint.name, split: blueprint.split)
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

        if let profile = try context.fetch(FetchDescriptor<UserProfile>()).first {
            profile.location = request.location
            profile.equipment = request.equipment
            profile.level = request.level
            profile.daysPerWeek = request.daysPerWeek
            profile.updatedAt = .now
        } else {
            context.insert(UserProfile(
                location: request.location, equipment: request.equipment,
                level: request.level, daysPerWeek: request.daysPerWeek
            ))
        }

        try context.save()
        return program
    }
}
