import Foundation

enum TrainingLocation: String, CaseIterable, Identifiable {
    case home, gym

    var id: String { rawValue }
    var title: String { self == .home ? L("Evde", "At Home") : L("Spor Salonunda", "At the Gym") }
    var icon: String { self == .home ? "house.fill" : "building.2.fill" }
}

enum Equipment: String, CaseIterable, Identifiable {
    case dumbbells, bench, inclineBench, pullUpBar, resistanceBand, barbell, squatRack, cable, machines

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dumbbells: L("Dambıl", "Dumbbells")
        case .bench: L("Düz Sehpa (Bench)", "Flat Bench")
        case .inclineBench: L("Ayarlanabilir Sehpa", "Adjustable Bench")
        case .pullUpBar: L("Barfiks Barı", "Pull-up Bar")
        case .resistanceBand: L("Direnç Lastiği", "Resistance Band")
        case .barbell: L("Halter (Bar + Plaka)", "Barbell + Plates")
        case .squatRack: L("Squat Sehpası", "Squat Rack")
        case .cable: L("Kablo İstasyonu", "Cable Station")
        case .machines: L("Makineler", "Machines")
        }
    }

    var icon: String {
        switch self {
        case .dumbbells: "dumbbell.fill"
        case .bench: "bed.double.fill"
        case .inclineBench: "arrow.up.right.square.fill"
        case .pullUpBar: "figure.climbing"
        case .resistanceBand: "lasso"
        case .barbell: "figure.strengthtraining.traditional"
        case .squatRack: "square.split.2x1.fill"
        case .cable: "cable.connector"
        case .machines: "gearshape.2.fill"
        }
    }

    /// Ev kurulumunda sorulan ekipmanlar.
    static let homeSelectable: [Equipment] = [
        .dumbbells, .bench, .inclineBench, .pullUpBar, .resistanceBand, .barbell, .squatRack
    ]
}

extension Set where Element == Equipment {
    /// SwiftData'da tek String kolonunda saklamak için.
    var storageString: String { map(\.rawValue).sorted().joined(separator: ",") }

    init(storageString: String) {
        self = Set(storageString.split(separator: ",").compactMap { Equipment(rawValue: String($0)) })
    }

    /// Liste satırlarında gösterilen özet.
    func summaryText(separator: String = ", ") -> String {
        isEmpty ? L("Vücut ağırlığı", "Bodyweight") : map(\.title).sorted().joined(separator: separator)
    }
}

enum ExperienceLevel: String, CaseIterable, Identifiable {
    case beginner, intermediate, advanced

    var id: String { rawValue }
    var title: String {
        switch self {
        case .beginner: L("Başlangıç", "Beginner")
        case .intermediate: L("Orta", "Intermediate")
        case .advanced: L("İleri", "Advanced")
        }
    }
}

enum SplitType: String, CaseIterable, Identifiable {
    case fullBody, upperLower, pushPullLegs

    var id: String { rawValue }
    var title: String {
        switch self {
        case .fullBody: "Full Body"
        case .upperLower: L("Üst / Alt Vücut", "Upper / Lower")
        case .pushPullLegs: "Push / Pull / Legs"
        }
    }
    var shortTitle: String {
        switch self {
        case .fullBody: "Full Body"
        case .upperLower: L("Üst/Alt", "Upper/Lower")
        case .pushPullLegs: "PPL"
        }
    }

    /// Program adı, ör. "Full Body · 3 gün". Kayıtlı metin yerine her seferinde seçili dilde üretilir.
    func programName(dayCount: Int) -> String {
        "\(title) · \(dayCount) \(L("gün", "days"))"
    }

    /// Her kas grubunu haftada ~2 kez çalıştıracak şekilde frekansa göre öneri.
    static func recommended(daysPerWeek: Int) -> SplitType {
        switch daysPerWeek {
        case ...3: .fullBody
        case 4: .upperLower
        default: .pushPullLegs
        }
    }
}

/// Program günü şablonu. Veritabanında ham değeri saklanır; başlık ve odak metni
/// gösterim anında seçili dile göre üretilir (dil değişince eski programlar da çevrilir).
enum DayTemplateKind: String, CaseIterable {
    case fullBodyA, fullBodyB, fullBodyC
    case upperA, lowerA, upperB, lowerB
    case pushA, pullA, legsA, pushB, pullB, legsB

    var title: String {
        switch self {
        case .fullBodyA: "Full Body A"
        case .fullBodyB: "Full Body B"
        case .fullBodyC: "Full Body C"
        case .upperA: L("Üst Vücut A", "Upper Body A")
        case .lowerA: L("Alt Vücut A", "Lower Body A")
        case .upperB: L("Üst Vücut B", "Upper Body B")
        case .lowerB: L("Alt Vücut B", "Lower Body B")
        case .pushA: "Push A"
        case .pullA: "Pull A"
        case .legsA: "Legs A"
        case .pushB: "Push B"
        case .pullB: "Pull B"
        case .legsB: "Legs B"
        }
    }

    var focus: String {
        switch self {
        case .fullBodyA: L("Squat + yatay itiş/çekiş", "Squat + horizontal push/pull")
        case .fullBodyB: L("Tek bacak + dikey çekiş", "Single leg + vertical pull")
        case .fullBodyC: L("Arka zincir + üst vücut", "Posterior chain + upper body")
        case .upperA: L("Göğüs · Sırt · Omuz · Kol", "Chest · Back · Shoulders · Arms")
        case .lowerA: L("Ön bacak ağırlıklı", "Quad focused")
        case .upperB: L("Sırt · Üst göğüs · Omuz", "Back · Upper chest · Shoulders")
        case .lowerB: L("Arka bacak ve kalça ağırlıklı", "Hamstring and glute focused")
        case .pushA: L("Göğüs · Omuz · Triceps", "Chest · Shoulders · Triceps")
        case .pullA: L("Sırt · Arka omuz · Biceps", "Back · Rear delts · Biceps")
        case .legsA: L("Bacak · Kalça · Karın", "Legs · Glutes · Core")
        case .pushB: L("Üst göğüs · Omuz · Triceps", "Upper chest · Shoulders · Triceps")
        case .pullB: L("Sırt · Biceps", "Back · Biceps")
        case .legsB: L("Arka bacak · Kalça", "Hamstrings · Glutes")
        }
    }
}

enum MuscleGroup: String, CaseIterable, Identifiable {
    case chest, back, shoulders, biceps, triceps, quads, hamstrings, glutes, calves, core

    var id: String { rawValue }
    var title: String {
        switch self {
        case .chest: L("Göğüs", "Chest")
        case .back: L("Sırt", "Back")
        case .shoulders: L("Omuz", "Shoulders")
        case .biceps: "Biceps"
        case .triceps: "Triceps"
        case .quads: L("Ön Bacak", "Quads")
        case .hamstrings: L("Arka Bacak", "Hamstrings")
        case .glutes: L("Kalça", "Glutes")
        case .calves: L("Baldır", "Calves")
        case .core: L("Karın", "Core")
        }
    }
}

enum MovementPattern: String, CaseIterable {
    case horizontalPush, inclinePush, chestFly, verticalPush, lateralRaise, tricepsExtension
    case verticalPull, horizontalPull, rearDelt, bicepsCurl
    case squat, lunge, hinge, glute, kneeFlexion, calves, core

    var title: String {
        switch self {
        case .horizontalPush: L("Yatay itiş", "Horizontal push")
        case .inclinePush: L("Eğimli itiş", "Incline push")
        case .chestFly: L("Göğüs açış", "Chest fly")
        case .verticalPush: L("Dikey itiş", "Vertical push")
        case .lateralRaise: L("Yana açış", "Lateral raise")
        case .tricepsExtension: "Triceps"
        case .verticalPull: L("Dikey çekiş", "Vertical pull")
        case .horizontalPull: L("Yatay çekiş", "Horizontal pull")
        case .rearDelt: L("Arka omuz", "Rear delts")
        case .bicepsCurl: "Biceps"
        case .squat: "Squat"
        case .lunge: L("Tek bacak", "Single leg")
        case .hinge: L("Kalça menteşesi", "Hip hinge")
        case .glute: L("Kalça", "Glutes")
        case .kneeFlexion: L("Arka bacak bükme", "Leg curl")
        case .calves: L("Baldır", "Calves")
        case .core: L("Karın", "Core")
        }
    }

    var isCompound: Bool {
        switch self {
        case .horizontalPush, .inclinePush, .verticalPush, .verticalPull, .horizontalPull, .squat, .lunge, .hinge:
            true
        default:
            false
        }
    }

    /// Bu kalıp için uygun ekipman yoksa sırayla denenecek alternatifler.
    var fallbacks: [MovementPattern] {
        switch self {
        case .chestFly: [.inclinePush, .horizontalPush]
        case .inclinePush: [.horizontalPush]
        case .lateralRaise: [.verticalPush]
        case .rearDelt: [.horizontalPull]
        case .bicepsCurl: [.verticalPull]
        case .verticalPull: [.horizontalPull]
        case .hinge: [.glute, .kneeFlexion]
        case .kneeFlexion: [.hinge, .glute]
        case .glute: [.hinge]
        default: []
        }
    }
}
