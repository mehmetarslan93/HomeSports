import Foundation
import Observation
import SwiftData

/// Program oluşturucu kimin için açıldı.
enum BuilderPurpose {
    /// Uygulamanın ilk açılışı.
    case firstPerson
    /// Yeni kişi ekleme.
    case newPerson
    /// Var olan kişinin programını değiştirme.
    case edit(UserProfile)

    var person: UserProfile? {
        if case .edit(let person) = self { person } else { nil }
    }
}

/// Akıştaki adımlar. Hangi adımların görüneceği seçimlere göre değişir.
enum BuilderStep: Hashable {
    case name, mode, pregnancy, location, equipment, experience, days, safety, summary
}

@MainActor
@Observable
final class ProgramBuilderViewModel {
    let purpose: BuilderPurpose

    private(set) var mode: ProgramMode = .standard
    var location: TrainingLocation = .home
    var equipment: Set<Equipment> = []
    var level: ExperienceLevel = .beginner
    var daysPerWeek = 3
    var name = ""
    var colorIndex = 0
    var errorMessage: String?

    // Hamilelik
    /// Tamamlanmış gebelik haftası.
    var pregnancyWeek = 12
    /// Her program oluşturmada yeniden sorulur; kaydedilmez.
    var doctorApproved = false

    private(set) var stepIndex = 0
    private(set) var isMovingForward = true

    private let generator = ProgramGenerator()

    init(purpose: BuilderPurpose, existingCount: Int = 0) {
        self.purpose = purpose
        colorIndex = existingCount
        guard let person = purpose.person else { return }
        name = person.displayName
        colorIndex = person.colorIndex
        location = person.location
        equipment = person.equipment
        level = person.level
        daysPerWeek = person.daysPerWeek
        if let dueDate = person.dueDate {
            let week = PregnancyCalendar.week(dueDate: dueDate)
            pregnancyWeek = min(max(week, PregnancyCalendar.weekRange.lowerBound), PregnancyCalendar.weekRange.upperBound)
        }
        select(person.mode)
    }

    // MARK: Adımlar

    var steps: [BuilderStep] {
        var steps: [BuilderStep] = [.name, .mode]
        if isPrenatal { steps.append(.pregnancy) }
        steps.append(.location)
        if location == .home { steps.append(.equipment) }
        steps += [.experience, .days]
        if isPrenatal { steps.append(.safety) }
        steps.append(.summary)
        return steps
    }

    var step: BuilderStep { steps[min(stepIndex, steps.count - 1)] }
    var isFirstStep: Bool { stepIndex == 0 }
    var isLastStep: Bool { step == .summary }
    var progress: Double { Double(stepIndex + 1) / Double(steps.count) }

    var canContinue: Bool {
        switch step {
        case .name: !trimmedName.isEmpty
        case .safety: doctorApproved
        case .summary: !blueprint.days.allSatisfy(\.exercises.isEmpty)
        default: true
        }
    }

    func next() {
        guard canContinue, stepIndex < steps.count - 1 else { return }
        isMovingForward = true
        stepIndex += 1
    }

    func back() {
        guard stepIndex > 0 else { return }
        isMovingForward = false
        stepIndex -= 1
    }

    // MARK: Program

    var trimester: Trimester { Trimester(week: pregnancyWeek) }
    var isPrenatal: Bool { mode == .prenatal }
    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// Hamilelikte en çok 5 gün; yeni başlayan için 2–4 gün yeterli ama seçim serbest.
    var dayOptions: [Int] { isPrenatal ? [2, 3, 4, 5] : [2, 3, 4, 5, 6] }
    var selectableEquipment: [Equipment] { isPrenatal ? Equipment.prenatalHomeSelectable : Equipment.homeSelectable }
    var levelOptions: [ExperienceLevel] { isPrenatal ? [.beginner, .intermediate] : ExperienceLevel.allCases }

    var request: ProgramRequest {
        ProgramRequest(
            location: location, equipment: equipment, level: level, daysPerWeek: daysPerWeek,
            split: .recommended(daysPerWeek: daysPerWeek),
            mode: mode, trimester: trimester,
            dueDate: isPrenatal ? PregnancyCalendar.dueDate(week: pregnancyWeek) : nil,
            displayName: trimmedName
        )
    }

    /// Üretici saf ve ucuz olduğu için önizleme her değişiklikte canlı hesaplanır.
    var blueprint: ProgramBlueprint { generator.generate(request) }

    func select(_ newMode: ProgramMode) {
        mode = newMode
        guard newMode == .prenatal else { return }
        if level == .advanced { level = .intermediate }
        daysPerWeek = min(daysPerWeek, 5)
        equipment.formIntersection(Equipment.prenatalHomeSelectable)
    }

    func toggle(_ item: Equipment) {
        if equipment.contains(item) {
            equipment.remove(item)
        } else {
            equipment.insert(item)
        }
    }

    /// Başarılıysa true döner.
    func save(in context: ModelContext) -> Bool {
        guard canContinue else { return false }
        do {
            try ProgramRepository.replaceProgram(
                with: blueprint, request: request, person: purpose.person, colorIndex: colorIndex, in: context
            )
            return true
        } catch {
            errorMessage = L("Program kaydedilemedi: \(error.localizedDescription)", "Could not save the program: \(error.localizedDescription)")
            return false
        }
    }
}
