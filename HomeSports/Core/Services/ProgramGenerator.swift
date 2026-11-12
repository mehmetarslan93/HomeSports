import Foundation

// MARK: - Girdi / çıktı (saf değer tipleri; SwiftData'dan bağımsız, test edilebilir)

struct ProgramRequest: Equatable {
    var location: TrainingLocation
    var equipment: Set<Equipment>
    var level: ExperienceLevel
    var daysPerWeek: Int
    var split: SplitType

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
    let title: String
    let focus: String
    let exercises: [ExercisePrescription]
}

struct ProgramBlueprint: Equatable {
    let name: String
    let split: SplitType
    let days: [DayBlueprint]
    /// Eldeki ekipmanla (alternatifleri dahil) doldurulamayan hareket kalıpları.
    let unfilledPatterns: [MovementPattern]
}

// MARK: - Üretici

struct ProgramGenerator {
    private struct DayTemplate {
        let title: String
        let focus: String
        let slots: [MovementPattern]
    }

    private let catalog: [Exercise]

    init(catalog: [Exercise] = ExerciseCatalog.all) {
        self.catalog = catalog
    }

    func generate(_ request: ProgramRequest) -> ProgramBlueprint {
        let available = catalog.filter { $0.equipment.isSubset(of: request.effectiveEquipment) }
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
                guard let exercise = pick(slot, from: available, usedToday: usedToday, usedInProgram: usedInProgram) else {
                    if !unfilled.contains(slot) { unfilled.append(slot) }
                    continue
                }
                usedToday.insert(exercise.id)
                usedInProgram.insert(exercise.id)
                prescriptions.append(prescription(for: exercise, level: request.level))
            }

            days.append(DayBlueprint(title: template.title, focus: template.focus, exercises: prescriptions))
        }

        return ProgramBlueprint(
            name: "\(request.split.title) · \(dayCount) gün",
            split: request.split,
            days: days,
            unfilledPatterns: unfilled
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
        usedInProgram: Set<String>
    ) -> Exercise? {
        for candidatePattern in [pattern] + pattern.fallbacks {
            let best = available
                .filter { $0.pattern == candidatePattern && !usedToday.contains($0.id) }
                .map { (exercise: $0, score: $0.priority - (usedInProgram.contains($0.id) ? 12 : 0)) }
                .max { lhs, rhs in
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
                DayTemplate(title: "Full Body A", focus: "Squat + yatay itiş/çekiş",
                            slots: [.squat, .horizontalPush, .horizontalPull, .hinge, .verticalPush, .bicepsCurl, .core]),
                DayTemplate(title: "Full Body B", focus: "Tek bacak + dikey çekiş",
                            slots: [.lunge, .verticalPull, .inclinePush, .glute, .lateralRaise, .tricepsExtension, .core]),
                DayTemplate(title: "Full Body C", focus: "Arka zincir + üst vücut",
                            slots: [.hinge, .horizontalPush, .verticalPull, .squat, .rearDelt, .bicepsCurl, .tricepsExtension])
            ]
        case .upperLower:
            [
                DayTemplate(title: "Üst Vücut A", focus: "Göğüs · Sırt · Omuz · Kol",
                            slots: [.horizontalPush, .horizontalPull, .verticalPush, .verticalPull, .lateralRaise, .bicepsCurl, .tricepsExtension]),
                DayTemplate(title: "Alt Vücut A", focus: "Ön bacak ağırlıklı",
                            slots: [.squat, .hinge, .lunge, .calves, .core, .glute]),
                DayTemplate(title: "Üst Vücut B", focus: "Sırt · Üst göğüs · Omuz",
                            slots: [.verticalPull, .inclinePush, .horizontalPull, .lateralRaise, .tricepsExtension, .bicepsCurl, .rearDelt]),
                DayTemplate(title: "Alt Vücut B", focus: "Arka bacak ve kalça ağırlıklı",
                            slots: [.hinge, .lunge, .glute, .calves, .core, .kneeFlexion])
            ]
        case .pushPullLegs:
            [
                DayTemplate(title: "Push A", focus: "Göğüs · Omuz · Triceps",
                            slots: [.horizontalPush, .verticalPush, .inclinePush, .lateralRaise, .tricepsExtension, .chestFly]),
                DayTemplate(title: "Pull A", focus: "Sırt · Arka omuz · Biceps",
                            slots: [.verticalPull, .horizontalPull, .rearDelt, .bicepsCurl, .horizontalPull, .bicepsCurl]),
                DayTemplate(title: "Legs A", focus: "Bacak · Kalça · Karın",
                            slots: [.squat, .hinge, .lunge, .calves, .core, .glute]),
                DayTemplate(title: "Push B", focus: "Üst göğüs · Omuz · Triceps",
                            slots: [.inclinePush, .verticalPush, .horizontalPush, .lateralRaise, .tricepsExtension, .chestFly]),
                DayTemplate(title: "Pull B", focus: "Sırt · Biceps",
                            slots: [.horizontalPull, .verticalPull, .bicepsCurl, .rearDelt, .verticalPull, .bicepsCurl]),
                DayTemplate(title: "Legs B", focus: "Arka bacak · Kalça",
                            slots: [.hinge, .lunge, .glute, .calves, .core, .squat])
            ]
        }
    }
}
