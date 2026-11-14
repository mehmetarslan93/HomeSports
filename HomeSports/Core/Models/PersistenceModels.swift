import Foundation
import SwiftData

// Not: Enum'lar ve Set'ler SwiftData'da sorun çıkarmaması için raw String olarak saklanıyor.

@Model
final class UserProfile {
    var locationRaw: String
    var equipmentRaw: String
    var levelRaw: String
    var daysPerWeek: Int
    var updatedAt: Date
    /// `ProgramMode` ham değeri. Yeni sütunlar varsayılan değerli: SwiftData hafif migrasyonla uyumlu.
    var modeRaw: String = "standard"
    /// Tahmini doğum tarihi (yalnızca hamilelik modunda).
    var dueDate: Date?
    /// Kişinin adı (avatar ve karşılama).
    var displayName: String = ""
    /// Kişi kimliği. Program ve antrenmanlar `ownerID` ile buna bağlanır.
    var uuid: UUID = UUID()
    /// `PersonPalette` içindeki renk sırası.
    var colorIndex: Int = 0
    var createdAt: Date = Date.now

    init(location: TrainingLocation, equipment: Set<Equipment>, level: ExperienceLevel, daysPerWeek: Int) {
        self.locationRaw = location.rawValue
        self.equipmentRaw = equipment.storageString
        self.levelRaw = level.rawValue
        self.daysPerWeek = daysPerWeek
        self.updatedAt = .now
        self.uuid = UUID()
        self.createdAt = .now
    }

    var initial: String { displayName.first.map { String($0).uppercased() } ?? "?" }

    var location: TrainingLocation {
        get { TrainingLocation(rawValue: locationRaw) ?? .home }
        set { locationRaw = newValue.rawValue }
    }
    var equipment: Set<Equipment> {
        get { Set(storageString: equipmentRaw) }
        set { equipmentRaw = newValue.storageString }
    }
    var level: ExperienceLevel {
        get { ExperienceLevel(rawValue: levelRaw) ?? .beginner }
        set { levelRaw = newValue.rawValue }
    }
    var mode: ProgramMode {
        get { ProgramMode(rawValue: modeRaw) ?? .standard }
        set { modeRaw = newValue.rawValue }
    }
}

// MARK: - Program (plan)

@Model
final class WorkoutProgram {
    var uuid: UUID
    var name: String
    var splitRaw: String
    var createdAt: Date
    var modeRaw: String = "standard"
    /// Programın sahibi (`UserProfile.uuid`).
    var ownerID: UUID?
    /// Programın üretildiği trimester (1–3); genel programda 0.
    var trimesterRaw: Int = 0
    @Relationship(deleteRule: .cascade, inverse: \ProgramDay.program)
    var days: [ProgramDay] = []

    init(name: String, split: SplitType) {
        self.uuid = UUID()
        self.name = name
        self.splitRaw = split.rawValue
        self.createdAt = .now
    }

    var split: SplitType { SplitType(rawValue: splitRaw) ?? .fullBody }
    /// Seçili dilde program adı (kayıtlı `name` yalnızca oluşturulduğu andaki dildedir).
    var displayName: String {
        mode.programName(split: split, trimester: trimester ?? .second, dayCount: days.count)
    }
    var mode: ProgramMode { ProgramMode(rawValue: modeRaw) ?? .standard }
    var trimester: Trimester? { Trimester(rawValue: trimesterRaw) }
    var sortedDays: [ProgramDay] { days.sorted { $0.order < $1.order } }
}

@Model
final class ProgramDay {
    var title: String
    var focus: String
    var order: Int
    /// `DayTemplateKind` ham değeri; başlık ve odak metni bundan seçili dilde üretilir.
    var templateKey: String = ""
    var program: WorkoutProgram?
    @Relationship(deleteRule: .cascade, inverse: \PlannedExercise.day)
    var exercises: [PlannedExercise] = []

    init(title: String, focus: String, order: Int, templateKey: String = "") {
        self.title = title
        self.focus = focus
        self.order = order
        self.templateKey = templateKey
    }

    var displayTitle: String { DayTemplateKind(rawValue: templateKey)?.title ?? title }
    var displayFocus: String { DayTemplateKind(rawValue: templateKey)?.focus ?? focus }

    var sortedExercises: [PlannedExercise] { exercises.sorted { $0.order < $1.order } }
}

@Model
final class PlannedExercise {
    var exerciseID: String
    var order: Int
    var targetSets: Int
    var repsMin: Int
    var repsMax: Int
    var restSeconds: Int
    var day: ProgramDay?

    init(exerciseID: String, order: Int, targetSets: Int, repsMin: Int, repsMax: Int, restSeconds: Int) {
        self.exerciseID = exerciseID
        self.order = order
        self.targetSets = targetSets
        self.repsMin = repsMin
        self.repsMax = repsMax
        self.restSeconds = restSeconds
    }

    var exercise: Exercise? { ExerciseCatalog.exercise(id: exerciseID) }
    var prescriptionText: String { "\(targetSets) \(L("set", "sets")) × \(repsMin)–\(repsMax)" }
}

// MARK: - Antrenman kaydı (log)

@Model
final class WorkoutSession {
    var title: String
    var startedAt: Date
    var finishedAt: Date?
    var programUUID: UUID?
    var programDayOrder: Int?
    var templateKey: String = ""
    /// Antrenmanı yapan kişi (`UserProfile.uuid`).
    var ownerID: UUID?
    @Relationship(deleteRule: .cascade, inverse: \LoggedExercise.session)
    var exercises: [LoggedExercise] = []

    init(title: String, programUUID: UUID?, programDayOrder: Int?, templateKey: String = "") {
        self.title = title
        self.startedAt = .now
        self.programUUID = programUUID
        self.programDayOrder = programDayOrder
        self.templateKey = templateKey
    }

    var displayTitle: String { DayTemplateKind(rawValue: templateKey)?.title ?? title }

    var isFinished: Bool { finishedAt != nil }
    var sortedExercises: [LoggedExercise] { exercises.sorted { $0.order < $1.order } }
    var completedSetCount: Int { exercises.reduce(0) { $0 + $1.completedSets.count } }
    var totalSetCount: Int { exercises.reduce(0) { $0 + $1.sets.count } }
    /// Tamamlanan setlerin toplam hacmi (kg × tekrar).
    var totalVolume: Double { exercises.reduce(0) { $0 + $1.volume } }
    var duration: TimeInterval { (finishedAt ?? .now).timeIntervalSince(startedAt) }
}

@Model
final class LoggedExercise {
    var exerciseID: String
    /// Katalog değişse bile geçmişin okunabilir kalması için isim kopyası.
    var exerciseName: String
    var order: Int
    var repsMin: Int
    var repsMax: Int
    var restSeconds: Int
    /// Bir önceki antrenmandaki performans özeti (dilden bağımsız), ör. "10 kg × 12, 11, 10".
    var previousSummary: String?
    /// Önceki antrenmanda tüm setlerde üst tekrar sınırına ulaşıldıysa true (double progression).
    var suggestIncrease: Bool
    var session: WorkoutSession?
    @Relationship(deleteRule: .cascade, inverse: \LoggedSet.exercise)
    var sets: [LoggedSet] = []

    init(exerciseID: String, exerciseName: String, order: Int, repsMin: Int, repsMax: Int, restSeconds: Int) {
        self.exerciseID = exerciseID
        self.exerciseName = exerciseName
        self.order = order
        self.repsMin = repsMin
        self.repsMax = repsMax
        self.restSeconds = restSeconds
        self.suggestIncrease = false
    }

    var exercise: Exercise? { ExerciseCatalog.exercise(id: exerciseID) }
    /// Katalogda varsa seçili dildeki ad, yoksa kayıt anındaki kopya.
    var displayName: String { exercise?.name ?? exerciseName }
    var sortedSets: [LoggedSet] { sets.sorted { $0.order < $1.order } }
    var completedSets: [LoggedSet] { sortedSets.filter(\.isCompleted) }
    var volume: Double { completedSets.reduce(0) { $0 + $1.weight * Double($1.reps) } }
}

@Model
final class LoggedSet {
    var order: Int
    var weight: Double
    var reps: Int
    var isCompleted: Bool
    var completedAt: Date?
    var exercise: LoggedExercise?

    init(order: Int, weight: Double, reps: Int) {
        self.order = order
        self.weight = weight
        self.reps = reps
        self.isCompleted = false
    }
}
