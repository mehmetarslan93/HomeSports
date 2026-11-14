import Foundation

// MARK: - Girdi / çıktı (saf değer tipleri; SwiftData'dan bağımsız, test edilebilir)

struct ProgramRequest: Equatable {
    var location: TrainingLocation
    var equipment: Set<Equipment>
    var level: ExperienceLevel
    var daysPerWeek: Int
    var split: SplitType
    var mode: ProgramMode = .standard
    /// Yalnızca `mode == .prenatal` iken anlamlıdır.
    var trimester: Trimester = .second
    /// Profilde saklanan, üretimi etkilemeyen bilgiler.
    var dueDate: Date?
    var displayName = ""

    /// Salonda her şey var kabul edilir; ayarlanabilir sehpa düz sehpa olarak da kullanılabilir.
    var effectiveEquipment: Set<Equipment> {
        if location == .gym { return Set(Equipment.allCases) }
        var result = equipment
        if result.contains(.inclineBench) { result.insert(.bench) }
        return result
    }
}

struct ExercisePrescription: Equatable {
    let exercise: Exercise
    let sets: Int
    let repsMin: Int
    let repsMax: Int
    let restSeconds: Int
}

struct DayBlueprint: Equatable {
    let kind: DayTemplateKind
    var title: String { kind.title }
    var focus: String { kind.focus }
    let exercises: [ExercisePrescription]
}

struct ProgramBlueprint: Equatable {
    var name: String { mode.programName(split: split, trimester: trimester, dayCount: days.count) }
    let split: SplitType
    var mode: ProgramMode = .standard
    var trimester: Trimester = .second
    let days: [DayBlueprint]
    /// Eldeki ekipmanla (alternatifleri dahil) doldurulamayan hareket kalıpları.
    let unfilledPatterns: [MovementPattern]
}

// MARK: - Üretici

struct ProgramGenerator {
    private struct DayTemplate {
        let kind: DayTemplateKind
        let slots: [MovementPattern]
    }

    private let catalog: [Exercise]

    init(catalog: [Exercise] = ExerciseCatalog.all) {
        self.catalog = catalog
    }

    func generate(_ request: ProgramRequest) -> ProgramBlueprint {
        if request.mode == .prenatal { return generatePrenatal(request) }

        let available = catalog.filter { !$0.isPrenatal && $0.equipment.isSubset(of: request.effectiveEquipment) }
        let cycle = templates(for: request.split)
        let dayCount = min(max(request.daysPerWeek, 1), 7)
        let slotLimit = slotLimit(for: request.level)

        var usedInProgram = Set<String>()
        var unfilled: [MovementPattern] = []
        var days: [DayBlueprint] = []

        for index in 0..<dayCount {
            let template = cycle[index % cycle.count]
            var usedToday = Set<String>()
            var prescriptions: [ExercisePrescription] = []

            for slot in template.slots.prefix(slotLimit) {
                guard let exercise = pick(
                    slot, from: available, usedToday: usedToday, usedInProgram: usedInProgram,
                    beginner: request.level == .beginner
                ) else {
                    if !unfilled.contains(slot) { unfilled.append(slot) }
                    continue
                }
                usedToday.insert(exercise.id)
                usedInProgram.insert(exercise.id)
                prescriptions.append(prescription(for: exercise, level: request.level))
            }

            days.append(DayBlueprint(kind: template.kind, exercises: prescriptions))
        }

        return ProgramBlueprint(
            split: request.split,
            days: days,
            unfilledPatterns: unfilled
        )
    }

    // MARK: Hamilelik programı

    /// Yalnızca o trimesterde güvenli işaretlenmiş hamilelik hareketlerinden seçer.
    /// Seviye sınırı uygulanmaz: her gün nefes/hareketlilik ile başlar, pelvik taban ile biter.
    /// Doldurulamayan slot sessizce atlanır (ör. dambıl yoksa yana açış); uyarı gösterilmez.
    private func generatePrenatal(_ request: ProgramRequest) -> ProgramBlueprint {
        let available = catalog.filter {
            $0.trimesters.contains(request.trimester) && $0.equipment.isSubset(of: request.effectiveEquipment)
        }
        let cycle = prenatalTemplates
        let dayCount = min(max(request.daysPerWeek, 1), 7)

        var usedInProgram = Set<String>()
        var days: [DayBlueprint] = []

        for index in 0..<dayCount {
            let template = cycle[index % cycle.count]
            var usedToday = Set<String>()
            var prescriptions: [ExercisePrescription] = []

            for slot in template.slots {
                guard let exercise = pick(
                    slot, from: available, usedToday: usedToday, usedInProgram: usedInProgram,
                    fallbacks: prenatalFallbacks(for: slot)
                ) else { continue }
                usedToday.insert(exercise.id)
                usedInProgram.insert(exercise.id)
                prescriptions.append(prenatalPrescription(for: exercise, level: request.level, trimester: request.trimester))
            }

            days.append(DayBlueprint(kind: template.kind, exercises: prescriptions))
        }

        return ProgramBlueprint(
            split: request.split, mode: .prenatal, trimester: request.trimester, days: days, unfilledPatterns: []
        )
    }

    private var prenatalTemplates: [DayTemplate] {
        [
            DayTemplate(kind: .prenatalA, slots: [.breathing, .mobility, .squat, .horizontalPull, .glute, .horizontalPush, .core, .pelvicFloor]),
            DayTemplate(kind: .prenatalB, slots: [.mobility, .hinge, .inclinePush, .verticalPull, .lunge, .lateralRaise, .core, .pelvicFloor]),
            DayTemplate(kind: .prenatalC, slots: [.breathing, .mobility, .mobility, .glute, .calves, .core, .mobility, .pelvicFloor])
        ]
    }

    private func prenatalFallbacks(for pattern: MovementPattern) -> [MovementPattern] {
        switch pattern {
        case .lunge: [.squat, .glute]
        case .hinge: [.glute]
        case .inclinePush: [.horizontalPush]
        case .verticalPull: [.horizontalPull]
        case .lateralRaise: [.rearDelt, .verticalPush]
        default: []
        }
    }

    /// Orta şiddet: tükenişe gidilmez, tekrar aralığı yüksek, dinlenme rahat. Son trimesterde hacim azalır.
    private func prenatalPrescription(for exercise: Exercise, level: ExperienceLevel, trimester: Trimester) -> ExercisePrescription {
        let gentle = level == .beginner || trimester == .third
        let plan: (sets: Int, repsMin: Int, repsMax: Int, rest: Int)

        switch exercise.pattern {
        case .breathing:
            plan = (1, 8, 10, 30)
        case .mobility:
            plan = (2, 8, 10, 30)
        case .pelvicFloor:
            plan = (2, 8, 10, 45)
        case .core:
            plan = (2, 8, 12, 60)
        default:
            plan = (gentle ? 2 : 3, 10, 15, trimester == .third ? 90 : 75)
        }

        return ExercisePrescription(
            exercise: exercise, sets: plan.sets, repsMin: plan.repsMin, repsMax: plan.repsMax, restSeconds: plan.rest
        )
    }

    // MARK: Seçim

    /// Slot kalıbı için en iyi hareketi seçer; yoksa kalıbın alternatiflerine düşer.
    /// Programda daha önce kullanılan hareketlere küçük bir ceza uygulanır: ana hareketler sabit kalır,
    /// birbirine yakın alternatifler (ör. pull-up / chin-up) günler arasında dönüşür.
    private func pick(
        _ pattern: MovementPattern,
        from available: [Exercise],
        usedToday: Set<String>,
        usedInProgram: Set<String>,
        fallbacks: [MovementPattern]? = nil,
        beginner: Bool = false
    ) -> Exercise? {
        for candidatePattern in [pattern] + (fallbacks ?? pattern.fallbacks) {
            func score(_ exercise: Exercise) -> Int {
                var score = exercise.priority
                if usedInProgram.contains(exercise.id) { score -= 12 }
                if beginner && exercise.isAdvanced { score -= 60 }
                return score
            }
            let candidates: [(exercise: Exercise, score: Int)] = available
                .filter { $0.pattern == candidatePattern && !usedToday.contains($0.id) }
                .map { (exercise: $0, score: score($0)) }
            let best = candidates.max { lhs, rhs in
                lhs.score != rhs.score ? lhs.score < rhs.score : lhs.exercise.id > rhs.exercise.id
            }
            if let best { return best.exercise }
        }
        return nil
    }

    // MARK: Set / tekrar / dinlenme

    private func slotLimit(for level: ExperienceLevel) -> Int {
        switch level {
        case .beginner: 5
        case .intermediate: 6
        case .advanced: 7
        }
    }

    private func prescription(for exercise: Exercise, level: ExperienceLevel) -> ExercisePrescription {
        let compound = exercise.pattern.isCompound
        let heavy = !exercise.equipment.isDisjoint(with: [.barbell, .machines])
        let loaded = exercise.isExternallyLoaded

        let sets: Int
        if compound {
            sets = level == .advanced ? 4 : 3
        } else {
            sets = level == .beginner ? 2 : 3
        }

        let reps: ClosedRange<Int>
        let rest: Int
        if exercise.pattern == .core {
            reps = 10...20
            rest = 60
        } else if compound {
            if heavy {
                reps = 6...10
                rest = 150
            } else if loaded {
                reps = 8...12
                rest = 120
            } else {
                // Vücut ağırlığı: yük sabit olduğu için geniş tekrar aralığı.
                reps = 6...15
                rest = 90
            }
        } else {
            reps = loaded ? 12...15 : 12...20
            rest = 60
        }

        return ExercisePrescription(
            exercise: exercise, sets: sets, repsMin: reps.lowerBound, repsMax: reps.upperBound, restSeconds: rest
        )
    }

    // MARK: Şablonlar (slotlar önem sırasına göre; seviye limiti sondan keser)

    private func templates(for split: SplitType) -> [DayTemplate] {
        switch split {
        case .fullBody:
            [
                DayTemplate(kind: .fullBodyA, slots: [.squat, .horizontalPush, .horizontalPull, .hinge, .verticalPush, .bicepsCurl, .core]),
                DayTemplate(kind: .fullBodyB, slots: [.lunge, .verticalPull, .inclinePush, .glute, .lateralRaise, .tricepsExtension, .core]),
                DayTemplate(kind: .fullBodyC, slots: [.hinge, .horizontalPush, .verticalPull, .squat, .rearDelt, .bicepsCurl, .tricepsExtension])
            ]
        case .upperLower:
            [
                DayTemplate(kind: .upperA, slots: [.horizontalPush, .horizontalPull, .verticalPush, .verticalPull, .lateralRaise, .bicepsCurl, .tricepsExtension]),
                DayTemplate(kind: .lowerA, slots: [.squat, .hinge, .lunge, .calves, .core, .glute]),
                DayTemplate(kind: .upperB, slots: [.verticalPull, .inclinePush, .horizontalPull, .lateralRaise, .tricepsExtension, .bicepsCurl, .rearDelt]),
                DayTemplate(kind: .lowerB, slots: [.hinge, .lunge, .glute, .calves, .core, .kneeFlexion])
            ]
        case .pushPullLegs:
            [
                DayTemplate(kind: .pushA, slots: [.horizontalPush, .verticalPush, .inclinePush, .lateralRaise, .tricepsExtension, .chestFly]),
                DayTemplate(kind: .pullA, slots: [.verticalPull, .horizontalPull, .rearDelt, .bicepsCurl, .horizontalPull, .bicepsCurl]),
                DayTemplate(kind: .legsA, slots: [.squat, .hinge, .lunge, .calves, .core, .glute]),
                DayTemplate(kind: .pushB, slots: [.inclinePush, .verticalPush, .horizontalPush, .lateralRaise, .tricepsExtension, .chestFly]),
                DayTemplate(kind: .pullB, slots: [.horizontalPull, .verticalPull, .bicepsCurl, .rearDelt, .verticalPull, .bicepsCurl]),
                DayTemplate(kind: .legsB, slots: [.hinge, .lunge, .glute, .calves, .core, .squat])
            ]
        }
    }
}
