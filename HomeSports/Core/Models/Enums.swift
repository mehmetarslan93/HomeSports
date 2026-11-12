import Foundation

enum TrainingLocation: String, CaseIterable, Identifiable {
    case home, gym

    var id: String { rawValue }
    var title: String { self == .home ? "Evde" : "Spor Salonunda" }
    var icon: String { self == .home ? "house.fill" : "building.2.fill" }
}

enum Equipment: String, CaseIterable, Identifiable {
    case dumbbells, bench, inclineBench, pullUpBar, resistanceBand, barbell, squatRack, cable, machines

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dumbbells: "Dambıl"
        case .bench: "Düz Sehpa (Bench)"
        case .inclineBench: "Ayarlanabilir Sehpa"
        case .pullUpBar: "Barfiks Barı"
        case .resistanceBand: "Direnç Lastiği"
        case .barbell: "Halter (Bar + Plaka)"
        case .squatRack: "Squat Sehpası"
        case .cable: "Kablo İstasyonu"
        case .machines: "Makineler"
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
}

enum ExperienceLevel: String, CaseIterable, Identifiable {
    case beginner, intermediate, advanced

    var id: String { rawValue }
    var title: String {
        switch self {
        case .beginner: "Başlangıç"
        case .intermediate: "Orta"
        case .advanced: "İleri"
        }
    }
}

enum SplitType: String, CaseIterable, Identifiable {
    case fullBody, upperLower, pushPullLegs

    var id: String { rawValue }
    var title: String {
        switch self {
        case .fullBody: "Full Body"
        case .upperLower: "Upper / Lower"
        case .pushPullLegs: "Push / Pull / Legs"
        }
    }
    var shortTitle: String {
        switch self {
        case .fullBody: "Full Body"
        case .upperLower: "Üst/Alt"
        case .pushPullLegs: "PPL"
        }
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

enum MuscleGroup: String, CaseIterable, Identifiable {
    case chest, back, shoulders, biceps, triceps, quads, hamstrings, glutes, calves, core

    var id: String { rawValue }
    var title: String {
        switch self {
        case .chest: "Göğüs"
        case .back: "Sırt"
        case .shoulders: "Omuz"
        case .biceps: "Biceps"
        case .triceps: "Triceps"
        case .quads: "Ön Bacak"
        case .hamstrings: "Arka Bacak"
        case .glutes: "Kalça"
        case .calves: "Baldır"
        case .core: "Karın"
        }
    }
}

enum MovementPattern: String, CaseIterable {
    case horizontalPush, inclinePush, chestFly, verticalPush, lateralRaise, tricepsExtension
    case verticalPull, horizontalPull, rearDelt, bicepsCurl
    case squat, lunge, hinge, glute, kneeFlexion, calves, core

    var title: String {
        switch self {
        case .horizontalPush: "Yatay itiş"
        case .inclinePush: "Eğimli itiş"
        case .chestFly: "Göğüs açış"
        case .verticalPush: "Dikey itiş"
        case .lateralRaise: "Yana açış"
        case .tricepsExtension: "Triceps"
        case .verticalPull: "Dikey çekiş"
        case .horizontalPull: "Yatay çekiş"
        case .rearDelt: "Arka omuz"
        case .bicepsCurl: "Biceps"
        case .squat: "Squat"
        case .lunge: "Tek bacak"
        case .hinge: "Kalça menteşesi"
        case .glute: "Kalça"
        case .kneeFlexion: "Arka bacak bükme"
        case .calves: "Baldır"
        case .core: "Karın"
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
