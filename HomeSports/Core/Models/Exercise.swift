import Foundation

/// Statik katalog öğesi. Kullanıcı verisi değil; bu yüzden SwiftData modeli değil, değer tipi.
struct Exercise: Identifiable, Hashable {
    let id: String
    let name: String
    let pattern: MovementPattern
    let primaryMuscle: MuscleGroup
    let secondaryMuscles: [MuscleGroup]
    /// Hareketi yapmak için gereken ekipmanların tamamı. Boş = sadece vücut ağırlığı.
    let equipment: Set<Equipment>
    /// Hipertrofi açısından tercih önceliği (yüksek = daha iyi seçenek).
    let priority: Int
    /// Takip ekranındaki +/- adımı (kg).
    let weightStep: Double
    let steps: [String]
    let tips: [String]

    /// Dışarıdan yük eklenebiliyor mu (dambıl/halter/kablo/makine)?
    var isExternallyLoaded: Bool {
        !equipment.isDisjoint(with: [.dumbbells, .barbell, .cable, .machines])
    }

    /// Belirli bir video ID'si uydurmak yerine YouTube aramasına yönlendirir.
    /// İleride pakete gömülü videolar için `Bundle.main.url(forResource: id, withExtension: "mp4")` eklenebilir.
    var videoURL: URL? {
        var components = URLComponents(string: "https://www.youtube.com/results")
        components?.queryItems = [URLQueryItem(name: "search_query", value: "\(name) nasıl yapılır doğru form")]
        return components?.url
    }

    static func == (lhs: Exercise, rhs: Exercise) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
