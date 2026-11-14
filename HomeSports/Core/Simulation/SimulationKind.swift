import CoreGraphics

/// Çöp adam iskeletinin eklemleri. Sıra, üretilen poz dizilerinin sırasıdır.
enum SimulationJoint: Int, CaseIterable {
    case head, shoulder, hip, elbowA, handA, elbowB, handB, kneeA, footA, kneeB, footB
}

struct SimulationSegment: Equatable {
    let from: CGPoint
    let to: CGPoint
    /// 1 = ince ayak, 2 = bar/direk, 3 = sehpa yüzeyi.
    let weight: Int
}

/// Bir hareketin iki uç pozu (birim karede, y aşağı doğru). Aradaki kareler enterpolasyonla üretilir.
struct SimulationData: Equatable {
    let isFrontView: Bool
    /// Kasın uzadığı uç (ör. squat'ta dip nokta).
    let stretched: [CGPoint]
    /// Kasın kısaldığı uç (ör. squat'ta ayakta).
    let contracted: [CGPoint]
    let scenery: [SimulationSegment]
    /// Sabit tutunma noktaları (ör. yandan görünümde barfiks barı).
    let anchors: [CGPoint]

    func pose(at progress: Double) -> [CGPoint] {
        zip(stretched, contracted).map { start, end in
            CGPoint(x: start.x + (end.x - start.x) * progress, y: start.y + (end.y - start.y) * progress)
        }
    }
}

enum SimulationProp: Equatable {
    case none, dumbbells, barbell, bar
}

/// Animasyonu olan hareket biçimleri. Pozlar `tools/gen_simulations.py` ile üretilir.
enum SimulationKind: String, CaseIterable {
    case benchPress, floorPress, pushUp, declinePushUp, pikePushUp, inclinePress
    case flyLying, flyStanding, overheadPress, lateralRaise, reverseFly
    case tricepsOverhead, pushdown, dip
    case pullUp, pulldown, row, curl
    case squat, lunge, hinge, hipThrust, gluteBridge, legCurl, slidingCurl, calfRaise
    case crunch, reverseCrunch, hangingKneeRaise, superman
}

extension Exercise {
    /// Harekete en yakın animasyon. Katalogda özel durumu olmayan hareketler kalıbının varsayılanını kullanır.
    var simulationKind: SimulationKind {
        switch id {
        case "push_up", "wide_push_up", "diamond_push_up": return .pushUp
        case "decline_push_up": return .declinePushUp
        case "pike_push_up": return .pikePushUp
        case "db_floor_press": return .floorPress
        case "db_fly": return .flyLying
        case "bench_dip": return .dip
        case "cable_pushdown": return .pushdown
        case "lat_pulldown", "band_pulldown": return .pulldown
        case "superman_pull", "prone_ytw": return .superman
        case "single_leg_glute_bridge", "pn_glute_bridge": return .gluteBridge
        case "sliding_leg_curl": return .slidingCurl
        case "hanging_knee_raise": return .hangingKneeRaise
        case "reverse_crunch": return .reverseCrunch
        default: break
        }

        switch pattern {
        case .horizontalPush: return .benchPress
        case .inclinePush: return .inclinePress
        case .chestFly: return .flyStanding
        case .verticalPush: return .overheadPress
        case .lateralRaise: return .lateralRaise
        case .tricepsExtension: return .tricepsOverhead
        case .verticalPull: return .pullUp
        case .horizontalPull: return .row
        case .rearDelt: return .reverseFly
        case .bicepsCurl: return .curl
        case .squat: return .squat
        case .lunge: return .lunge
        case .hinge: return .hinge
        case .glute: return .hipThrust
        case .kneeFlexion: return .legCurl
        case .calves: return .calfRaise
        case .core: return .crunch
        // Bu kalıpların animasyonu yok; `showsSimulation == false` olduğu için gösterilmez.
        case .mobility, .pelvicFloor, .breathing: return .squat
        }
    }

    var simulationProp: SimulationProp {
        if simulationKind == .pulldown { return .bar }
        if equipment.contains(.barbell) { return .barbell }
        if equipment.contains(.dumbbells) { return .dumbbells }
        return .none
    }
}

/// Animasyonun zamanlaması: güçlü kaldırış, kısa sıkma, yavaş iniş. Tempo ipuçları da buradan gelir.
struct SimulationTempo: Equatable {
    var concentric: Double = 1.1
    var squeeze: Double = 0.5
    var eccentric: Double = 2.6
    var rest: Double = 0.4

    enum Phase: Equatable { case concentric, squeeze, eccentric, rest }

    var cycle: Double { concentric + squeeze + eccentric + rest }

    /// 0 = gerilmiş uç, 1 = kasılmış uç.
    func state(at time: Double) -> (phase: Phase, progress: Double) {
        var t = time.truncatingRemainder(dividingBy: cycle)
        if t < 0 { t += cycle }
        if t < concentric { return (.concentric, Self.ease(t / concentric)) }
        t -= concentric
        if t < squeeze { return (.squeeze, 1) }
        t -= squeeze
        if t < eccentric { return (.eccentric, 1 - Self.ease(t / eccentric)) }
        return (.rest, 0)
    }

    private static func ease(_ x: Double) -> Double {
        x * x * (3 - 2 * x)
    }
}
