import Foundation
import SwiftData

@MainActor
struct WorkoutSessionService {
    let context: ModelContext

    /// Kişinin yarım kalmış antrenmanı.
    func unfinishedSession(owner: UUID?) -> WorkoutSession? {
        let descriptor = FetchDescriptor<WorkoutSession>(
            predicate: #Predicate { $0.finishedAt == nil },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        return (try? context.fetch(descriptor))?.first { $0.ownerID == owner }
    }

    /// Program gününden yeni bir oturum oluşturur. Oturum hemen diske yazılır;
    /// uygulama antrenman ortasında kapansa bile veri kaybolmaz.
    func start(day: ProgramDay) -> WorkoutSession {
        let session = WorkoutSession(
            title: day.displayTitle, programUUID: day.program?.uuid, programDayOrder: day.order,
            templateKey: day.templateKey
        )
        let owner = day.program?.ownerID
        session.ownerID = owner
        context.insert(session)

        for planned in day.sortedExercises {
            let previous = lastCompletedSets(of: planned.exerciseID, owner: owner)

            let logged = LoggedExercise(
                exerciseID: planned.exerciseID,
                exerciseName: planned.exercise?.name ?? planned.exerciseID,
                order: planned.order,
                repsMin: planned.repsMin,
                repsMax: planned.repsMax,
                restSeconds: planned.restSeconds
            )
            context.insert(logged)
            logged.session = session

            if !previous.isEmpty {
                logged.previousSummary = summary(of: previous)
                // Hamilelikte amaç yükü artırmak değil, formu korumaktır: artış önerilmez.
                logged.suggestIncrease = planned.exercise?.isPrenatal != true
                    && previous.count >= planned.targetSets
                    && previous.allSatisfy { $0.reps >= planned.repsMax }
            }

            for index in 0..<planned.targetSets {
                // Önceki performansla ön-doldur: kullanıcı çoğu zaman sadece "tamamla"ya basar.
                let reference = previous.indices.contains(index) ? previous[index] : previous.last
                let set = LoggedSet(
                    order: index,
                    weight: reference?.weight ?? 0,
                    reps: reference?.reps ?? planned.repsMin
                )
                context.insert(set)
                set.exercise = logged
            }
        }

        try? context.save()
        return session
    }

    /// Hareketin, aynı kişinin en son bitirdiği antrenmandaki tamamlanmış setleri.
    private func lastCompletedSets(of exerciseID: String, owner: UUID?) -> [LoggedSet] {
        let descriptor = FetchDescriptor<LoggedExercise>(
            predicate: #Predicate { $0.exerciseID == exerciseID }
        )
        let history = (try? context.fetch(descriptor)) ?? []
        let latest = history
            .filter { $0.session?.finishedAt != nil && $0.session?.ownerID == owner && !$0.completedSets.isEmpty }
            .max { ($0.session?.startedAt ?? .distantPast) < ($1.session?.startedAt ?? .distantPast) }
        return latest?.completedSets ?? []
    }

    private func summary(of sets: [LoggedSet]) -> String {
        let sameWeight = Set(sets.map(\.weight)).count == 1
        if sameWeight, let weight = sets.first?.weight {
            let reps = sets.map { String($0.reps) }.joined(separator: ", ")
            return weight > 0 ? "\(weight.kgText) kg × \(reps)" : "× \(reps)"
        }
        return sets.map { "\($0.weight.kgText)×\($0.reps)" }.joined(separator: " · ")
    }
}
