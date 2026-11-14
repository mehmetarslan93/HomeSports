import Foundation

/// "Bu tempoyla devam edersem X hafta sonra nerede olurum?" sorusunun modeli.
/// Double progression kuralını ileri sarar: önce tekrarlar üst sınıra çıkar, sonra ağırlık bir adım artar
/// ve tekrarlar alt sınıra döner. Ekipman sınırına gelince hangi hafta tıkanacağını da söyler.
struct ProgressionSimulator: Equatable {
    enum Pace: String, CaseIterable, Identifiable {
        case conservative, realistic, optimistic
        var id: String { rawValue }

        var title: String {
            switch self {
            case .conservative: L("Temkinli", "Conservative")
            case .realistic: L("Gerçekçi", "Realistic")
            case .optimistic: L("İyimser", "Optimistic")
            }
        }
    }

    struct Point: Identifiable, Equatable {
        let week: Int
        let weight: Double
        let reps: [Int]
        var id: Int { week }
        var topSetOneRepMax: Double {
            ProgressAnalytics.estimatedOneRepMax(weight: weight, reps: reps.first ?? 0)
        }
        var totalReps: Int { reps.reduce(0, +) }
    }

    struct Result: Equatable {
        let points: [Point]
        /// Ağırlık artık artırılamadığı ve tekrarlar üst sınıra dayandığı ilk hafta (yoksa nil).
        let stallWeek: Int?
    }

    var startWeight: Double
    /// Bir sonraki ağırlığa geçiş adımı (kg). 0 = yük eklenemeyen hareket.
    var weightStep: Double
    /// Eldeki en ağır seçenek (ör. dambıl başına 10 kg). nil = sınır yok.
    var maxWeight: Double?
    var sets: Int
    var repsMin: Int
    var repsMax: Int
    /// Bu hareketin haftada kaç kez yapıldığı.
    var sessionsPerWeek: Int
    var weeks: Int
    var pace: Pace

    /// Bir antrenmanda tüm setlere toplam kaç tekrar eklendiği.
    private var repsGainedPerSession: Int {
        switch pace {
        case .conservative: 1
        case .realistic: max(1, sets / 2 + sets % 2)
        case .optimistic: max(1, sets)
        }
    }

    func run() -> Result {
        let setCount = max(1, sets)
        let low = max(1, repsMin), high = max(low, repsMax)
        var weight = max(0, startWeight)
        var reps = Array(repeating: low, count: setCount)
        var points = [Point(week: 0, weight: weight, reps: reps)]
        var stallWeek: Int?

        for week in 1...max(1, weeks) {
            for _ in 0..<max(1, sessionsPerWeek) {
                if reps.allSatisfy({ $0 >= high }) {
                    // Önceki antrenmanda tüm setler üst sınırdaydı: ağırlığı artır.
                    let next = weight + weightStep
                    let canIncrease = weightStep > 0 && (maxWeight.map { next <= $0 + 0.0001 } ?? true)
                    if canIncrease {
                        weight = next
                        reps = Array(repeating: low, count: setCount)
                    } else if stallWeek == nil {
                        stallWeek = week
                    }
                    continue
                }
                // Kazanılan tekrarlar en geride kalan setten başlayarak dağıtılır.
                for _ in 0..<repsGainedPerSession {
                    guard let target = reps.indices.min(by: { reps[$0] < reps[$1] }), reps[target] < high else { break }
                    reps[target] += 1
                }
            }
            points.append(Point(week: week, weight: weight, reps: reps))
        }
        return Result(points: points, stallWeek: stallWeek)
    }
}
