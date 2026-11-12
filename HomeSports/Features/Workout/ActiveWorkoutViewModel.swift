import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class ActiveWorkoutViewModel {
    let session: WorkoutSession
    let exercises: [LoggedExercise]

    private(set) var exerciseIndex = 0
    private(set) var selectedSetIndex = 0

    /// Dinlenme sayacı tarih tabanlıdır; uygulama arka plana gidip gelse de doğru kalır.
    private(set) var restStartDate: Date?
    private(set) var restEndDate: Date?

    /// Haptik tetikleyicileri (View tarafında .sensoryFeedback ile dinlenir).
    private(set) var completedTick = 0
    private(set) var restFinishedTick = 0

    private let context: ModelContext

    init(session: WorkoutSession, context: ModelContext) {
        self.session = session
        self.context = context
        self.exercises = session.sortedExercises
        // Yarım kalan antrenmana dönülürse ilk eksik hareketten devam et.
        if let firstOpen = exercises.firstIndex(where: { $0.sets.contains { !$0.isCompleted } }) {
            exerciseIndex = firstOpen
        }
        selectFirstOpenSet()
    }

    // MARK: Okuma

    var currentExercise: LoggedExercise? {
        exercises.indices.contains(exerciseIndex) ? exercises[exerciseIndex] : nil
    }

    var currentSets: [LoggedSet] { currentExercise?.sortedSets ?? [] }

    var selectedSet: LoggedSet? {
        let sets = currentSets
        return sets.indices.contains(selectedSetIndex) ? sets[selectedSetIndex] : nil
    }

    var weightStep: Double { currentExercise?.exercise?.weightStep ?? 1 }
    var canGoPrevious: Bool { exerciseIndex > 0 }
    var canGoNext: Bool { exerciseIndex < exercises.count - 1 }
    var isEverythingDone: Bool { session.totalSetCount > 0 && session.completedSetCount == session.totalSetCount }

    var progress: Double {
        let total = session.totalSetCount
        return total == 0 ? 0 : Double(session.completedSetCount) / Double(total)
    }

    // MARK: Gezinme

    func goToExercise(_ index: Int) {
        guard exercises.indices.contains(index) else { return }
        exerciseIndex = index
        selectFirstOpenSet()
    }

    func selectSet(_ index: Int) {
        guard currentSets.indices.contains(index) else { return }
        selectedSetIndex = index
    }

    // MARK: Giriş

    func adjustWeight(by delta: Double) {
        guard let set = selectedSet else { return }
        set.weight = max(0, set.weight + delta)
    }

    func adjustReps(by delta: Int) {
        guard let set = selectedSet else { return }
        set.reps = max(0, set.reps + delta)
    }

    /// Seçili set tamamlanmışsa geri alır, değilse tamamlar ve dinlenmeyi başlatır.
    func toggleSelectedSet() {
        guard let exercise = currentExercise, let set = selectedSet else { return }

        if set.isCompleted {
            set.isCompleted = false
            set.completedAt = nil
            save()
            return
        }

        set.isCompleted = true
        set.completedAt = .now
        completedTick += 1

        // Girilen ağırlığı aynı hareketin kalan setlerine taşı (çoğu zaman aynı ağırlıkla devam edilir).
        for other in exercise.sortedSets where !other.isCompleted {
            other.weight = set.weight
        }

        startRest(seconds: exercise.restSeconds)
        advance()
        save()
    }

    func addSet() {
        guard let exercise = currentExercise else { return }
        let last = exercise.sortedSets.last
        let set = LoggedSet(
            order: (last?.order ?? -1) + 1,
            weight: last?.weight ?? 0,
            reps: last?.reps ?? exercise.repsMin
        )
        context.insert(set)
        set.exercise = exercise
        save()
        selectedSetIndex = exercise.sortedSets.count - 1
    }

    // MARK: Dinlenme

    func extendRest(by seconds: TimeInterval) {
        guard let end = restEndDate else { return }
        restEndDate = end.addingTimeInterval(seconds)
    }

    func skipRest() {
        restStartDate = nil
        restEndDate = nil
    }

    func restDidFinish() {
        restFinishedTick += 1
        skipRest()
    }

    private func startRest(seconds: Int) {
        guard seconds > 0 else { return }
        restStartDate = .now
        restEndDate = Date.now.addingTimeInterval(TimeInterval(seconds))
    }

    // MARK: Bitirme

    /// Antrenmanı bitirir. Hiç set tamamlanmadıysa false döner (çağıran taraf oturumu atmalıdır).
    func finish() -> Bool {
        skipRest()
        guard session.completedSetCount > 0 else { return false }
        session.finishedAt = .now
        save()
        return true
    }

    // MARK: Yardımcılar

    private func advance() {
        if let nextOpen = currentSets.firstIndex(where: { !$0.isCompleted }) {
            selectedSetIndex = nextOpen
            return
        }
        // Hareket bitti: sıradaki tamamlanmamış harekete geç.
        let upcoming = exercises.indices.first { index in
            index > exerciseIndex && exercises[index].sets.contains { !$0.isCompleted }
        }
        if let upcoming {
            exerciseIndex = upcoming
            selectFirstOpenSet()
        }
    }

    private func selectFirstOpenSet() {
        selectedSetIndex = currentSets.firstIndex { !$0.isCompleted } ?? max(0, currentSets.count - 1)
    }

    private func save() {
        try? context.save()
    }
}
