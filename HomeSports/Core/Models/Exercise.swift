import Foundation

/// Statik katalog öğesi. Kullanıcı verisi değil; bu yüzden SwiftData modeli değil, değer tipi.
struct Exercise: Identifiable, Hashable {
    let id: String
    /// Türkçe (temel dil) içerik. Diğer diller `ExerciseTranslations` üzerinden gelir.
    let baseName: String
    let pattern: MovementPattern
    let primaryMuscle: MuscleGroup
    let secondaryMuscles: [MuscleGroup]
    /// Hareketi yapmak için gereken ekipmanların tamamı. Boş = sadece vücut ağırlığı.
    let equipment: Set<Equipment>
    /// Hipertrofi açısından tercih önceliği (yüksek = daha iyi seçenek).
    let priority: Int
    /// Takip ekranındaki +/- adımı (kg).
    let weightStep: Double
    let baseSteps: [String]
    let baseTips: [String]
    /// Hareketin güvenle yapılabileceği trimesterler. Boş = genel katalog hareketi (hamilelik programına girmez).
    var trimesters: Set<Trimester> = []
    /// Çöp adam animasyonu harekete gerçekten benziyorsa true. Benzemiyorsa simülasyon gizlenir.
    var showsSimulation = true

    var isPrenatal: Bool { !trimesters.isEmpty }
    var isAdvanced: Bool { ExerciseCatalog.advancedIDs.contains(id) }

    private var translation: ExerciseTranslation? {
        L10n.language == .en ? ExerciseTranslations.english[id] : nil
    }

    var name: String { translation?.name ?? baseName }
    var steps: [String] { translation?.steps ?? baseSteps }
    var tips: [String] { translation?.tips ?? baseTips }

    /// Dışarıdan yük eklenebiliyor mu (dambıl/halter/kablo/makine)?
    var isExternallyLoaded: Bool {
        !equipment.isDisjoint(with: [.dumbbells, .barbell, .cable, .machines])
    }

    /// Belirli bir video ID'si uydurmak yerine YouTube aramasına yönlendirir.
    /// İleride pakete gömülü videolar için `Bundle.main.url(forResource: id, withExtension: "mp4")` eklenebilir.
    var videoURL: URL? {
        var components = URLComponents(string: "https://www.youtube.com/results")
        let query = L("\(name) nasıl yapılır doğru form", "\(name) proper form tutorial")
        components?.queryItems = [URLQueryItem(name: "search_query", value: query)]
        return components?.url
    }

    static func == (lhs: Exercise, rhs: Exercise) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct ExerciseTranslation {
    let name: String
    let steps: [String]
    let tips: [String]
}
