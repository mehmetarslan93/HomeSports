import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class ProgramBuilderViewModel {
    var location: TrainingLocation = .home
    var equipment: Set<Equipment> = []
    var level: ExperienceLevel = .beginner
    var daysPerWeek = 3
    /// nil = gün sayısına göre otomatik öneri.
    var splitOverride: SplitType?
    var errorMessage: String?

    private let generator = ProgramGenerator()
    private var didLoadProfile = false

    var recommendedSplit: SplitType { .recommended(daysPerWeek: daysPerWeek) }
    var split: SplitType { splitOverride ?? recommendedSplit }

    var request: ProgramRequest {
        ProgramRequest(location: location, equipment: equipment, level: level, daysPerWeek: daysPerWeek, split: split)
    }

    /// Üretici saf ve ucuz olduğu için önizleme her değişiklikte canlı hesaplanır.
    var blueprint: ProgramBlueprint { generator.generate(request) }

    var isBodyweightOnly: Bool { location == .home && equipment.isEmpty }

    func loadIfNeeded(profile: UserProfile?) {
        guard !didLoadProfile else { return }
        didLoadProfile = true
        guard let profile else { return }
        location = profile.location
        equipment = profile.equipment
        level = profile.level
        daysPerWeek = profile.daysPerWeek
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
        do {
            try ProgramRepository.replaceProgram(with: blueprint, request: request, in: context)
            return true
        } catch {
            errorMessage = L("Program kaydedilemedi: \(error.localizedDescription)", "Could not save the program: \(error.localizedDescription)")
            return false
        }
    }
}
