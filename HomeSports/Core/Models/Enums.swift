import Foundation

enum TrainingLocation: String, CaseIterable, Identifiable {
    case home, gym

    var id: String { rawValue }
    var title: String { self == .home ? L("Evde", "At Home") : L("Spor Salonunda", "At the Gym") }
    var icon: String { self == .home ? "house.fill" : "building.2.fill" }
}

enum Equipment: String, CaseIterable, Identifiable {
    case dumbbells, bench, inclineBench, pullUpBar, resistanceBand, barbell, squatRack, cable, machines, pilatesBall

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
        case .pilatesBall: L("Pilates Topu", "Exercise Ball")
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
        case .pilatesBall: "circle.circle.fill"
        }
    }

    /// Ev kurulumunda sorulan ekipmanlar.
    static let homeSelectable: [Equipment] = [
        .dumbbells, .bench, .inclineBench, .pullUpBar, .resistanceBand, .barbell, .squatRack
    ]

    /// Hamilelik programında evde sorulan ekipmanlar (yalnızca hamilelik hareketlerinin kullandıkları).
    static let prenatalHomeSelectable: [Equipment] = [
        .pilatesBall, .resistanceBand, .dumbbells, .inclineBench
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
    case prenatalA, prenatalB, prenatalC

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
        case .prenatalA: L("Güç A", "Strength A")
        case .prenatalB: L("Güç B", "Strength B")
        case .prenatalC: L("Hareketlilik ve Rahatlama", "Mobility & Relaxation")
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
        case .prenatalA: L("Bacak · Sırt · Kalça · Pelvik taban", "Legs · Back · Glutes · Pelvic floor")
        case .prenatalB: L("Arka zincir · Üst vücut · Denge", "Posterior chain · Upper body · Stability")
        case .prenatalC: L("Nefes · Esneme · Hafif kalça çalışması", "Breathing · Stretching · Gentle glute work")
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
    /// Yalnızca hamilelik programında kullanılan kalıplar.
    case mobility, pelvicFloor, breathing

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
        case .mobility: L("Hareketlilik", "Mobility")
        case .pelvicFloor: L("Pelvik taban", "Pelvic floor")
        case .breathing: L("Nefes", "Breathing")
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

// MARK: - Hamilelik

enum ProgramMode: String, CaseIterable, Identifiable {
    case standard, prenatal

    var id: String { rawValue }
    var title: String { self == .standard ? L("Genel Antrenman", "General Training") : L("Hamilelik", "Pregnancy") }
    var icon: String { self == .standard ? "dumbbell.fill" : "heart.circle.fill" }

    func programName(split: SplitType, trimester: Trimester, dayCount: Int) -> String {
        switch self {
        case .standard: split.programName(dayCount: dayCount)
        case .prenatal: "\(L("Hamilelik", "Pregnancy")) · \(trimester.title) · \(dayCount) \(L("gün", "days"))"
        }
    }
}

enum Trimester: Int, CaseIterable, Identifiable {
    case first = 1, second, third

    var id: Int { rawValue }
    var title: String { L("\(rawValue). Trimester", "Trimester \(rawValue)") }

    static let all = Set(Trimester.allCases)
    /// Denge ve yük gerektirdiği için son trimesterde önerilmeyen hareketler için.
    static let firstTwo: Set<Trimester> = [.first, .second]

    /// Tamamlanmış gebelik haftasına göre: 0–13 → 1, 14–27 → 2, 28+ → 3.
    init(week: Int) {
        switch week {
        case ..<14: self = .first
        case 14..<28: self = .second
        default: self = .third
        }
    }
}

/// Tahmini doğum tarihi ↔ gebelik haftası dönüşümü (40 hafta = 280 gün). Saf kod; test edilebilir.
enum PregnancyCalendar {
    static let totalDays = 280
    static let weekRange = 4...41

    /// Tamamlanmış gebelik günü sayısı (0...294 arasına sıkıştırılır).
    static func gestationalDays(dueDate: Date, now: Date = .now, calendar: Calendar = .current) -> Int {
        let from = calendar.startOfDay(for: now)
        let to = calendar.startOfDay(for: dueDate)
        let daysLeft = calendar.dateComponents([.day], from: from, to: to).day ?? 0
        return min(max(totalDays - daysLeft, 0), totalDays + 14)
    }

    /// Tamamlanmış hafta, ör. 24 hafta + 3 gün → 24.
    static func week(dueDate: Date, now: Date = .now, calendar: Calendar = .current) -> Int {
        gestationalDays(dueDate: dueDate, now: now, calendar: calendar) / 7
    }

    static func dueDate(week: Int, now: Date = .now, calendar: Calendar = .current) -> Date {
        let start = calendar.startOfDay(for: now)
        return calendar.date(byAdding: .day, value: totalDays - week * 7, to: start) ?? start
    }
}
