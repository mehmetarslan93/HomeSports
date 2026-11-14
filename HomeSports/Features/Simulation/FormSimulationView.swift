import SwiftUI

/// Hareketin tempolu çöp adam animasyonu. Video ya da internet gerektirmez.
struct FormSimulationView: View {
    let exercise: Exercise
    var compact = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isPlaying = true
    @State private var startDate = Date.now
    @State private var pausedElapsed: Double = 0

    private let tempo = SimulationTempo()

    var body: some View {
        let data = exercise.simulationKind.data

        VStack(spacing: 12) {
            TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: !isPlaying)) { timeline in
                let elapsed = isPlaying ? timeline.date.timeIntervalSince(startDate) : pausedElapsed
                let state = tempo.state(at: elapsed)

                VStack(spacing: 10) {
                    SimulationCanvas(data: data, prop: exercise.simulationProp, progress: state.progress)
                        .frame(height: compact ? 170 : 230)
                    PhaseCaption(phase: state.phase)
                }
            }

            HStack(spacing: 10) {
                Label(data.isFrontView ? L("Önden görünüm", "Front view") : L("Yandan görünüm", "Side view"),
                      systemImage: "eye")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    toggle()
                } label: {
                    Label(isPlaying ? L("Duraklat", "Pause") : L("Oynat", "Play"),
                          systemImage: isPlaying ? "pause.fill" : "play.fill")
                }
                .buttonStyle(PillButtonStyle())
            }

            if !compact {
                Text(L("Temsili animasyon: hareketin yönünü ve temposunu gösterir. Kaldırırken nefes ver, yavaşça inerken nefes al.",
                       "Illustrative animation: it shows the direction and tempo of the movement. Exhale as you lift, inhale as you lower slowly."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .onAppear {
            if reduceMotion { pause(at: tempo.concentric) }   // hareket azaltma açıksa kasılmış pozda dur
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L("Hareket simülasyonu", "Movement simulation"))
    }

    private func toggle() {
        if isPlaying {
            pause(at: Date.now.timeIntervalSince(startDate))
        } else {
            startDate = Date.now.addingTimeInterval(-pausedElapsed)
            isPlaying = true
        }
    }

    private func pause(at elapsed: Double) {
        pausedElapsed = elapsed
        isPlaying = false
    }
}

private struct PhaseCaption: View {
    let phase: SimulationTempo.Phase

    private var isEffort: Bool { phase == .concentric || phase == .squeeze }

    private var title: String {
        switch phase {
        case .concentric: L("GÜÇLÜ KALDIR", "DRIVE")
        case .squeeze: L("SIK", "SQUEEZE")
        case .eccentric: L("YAVAŞ İN", "LOWER SLOWLY")
        case .rest: L("HAZIRLAN", "RESET")
        }
    }

    private var breath: String {
        isEffort ? L("nefes ver", "exhale") : L("nefes al", "inhale")
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: isEffort ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
            Text(title).fontWeight(.heavy)
            Text("· \(breath)").foregroundStyle(.secondary)
        }
        .font(.subheadline)
        .foregroundStyle(isEffort ? Theme.accent : Theme.calm)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background((isEffort ? Theme.accent : Theme.calm).opacity(0.14), in: Capsule())
    }
}

/// Tek kareyi çizer; animasyon dışarıdan `progress` ile sürülür (test ve önizlemede sabit kare verilebilir).
struct SimulationCanvas: View {
    let data: SimulationData
    let prop: SimulationProp
    /// 0 = gerilmiş uç, 1 = kasılmış uç.
    let progress: Double

    var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            let origin = CGPoint(x: (size.width - side) / 2, y: (size.height - side) / 2)
            func map(_ point: CGPoint) -> CGPoint {
                CGPoint(x: origin.x + point.x * side, y: origin.y + point.y * side)
            }
            let limb = max(4, side * 0.034)
            let pose = data.pose(at: progress)
            func joint(_ joint: SimulationJoint) -> CGPoint { map(pose[joint.rawValue]) }

            let near = GraphicsContext.Shading.color(.primary)
            let far = GraphicsContext.Shading.color(.secondary.opacity(0.55))
            let sceneryShade = GraphicsContext.Shading.color(Color(.systemGray3))
            let propShade = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [Theme.accent, Theme.accentSecondary]),
                startPoint: map(CGPoint(x: 0, y: 0)), endPoint: map(CGPoint(x: 1, y: 1))
            )

            func stroke(_ points: [CGPoint], _ shading: GraphicsContext.Shading, width: CGFloat) {
                var path = Path()
                path.addLines(points)
                context.stroke(path, with: shading, style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }
            func disc(_ center: CGPoint, radius: CGFloat, _ shading: GraphicsContext.Shading) {
                context.fill(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                                                    width: radius * 2, height: radius * 2)), with: shading)
            }

            // Zemin ve sahne
            stroke([map(CGPoint(x: 0.02, y: 0.925)), map(CGPoint(x: 0.98, y: 0.925))],
                   .color(Color(.systemGray4)), width: 2)
            for segment in data.scenery {
                stroke([map(segment.from), map(segment.to)], sceneryShade, width: CGFloat(segment.weight) * limb * 0.45 + 1)
            }
            for anchor in data.anchors {
                disc(map(anchor), radius: limb * 0.8, sceneryShade)
            }

            // Uzak taraftaki uzuvlar soluk, yakın taraf belirgin
            stroke([joint(.shoulder), joint(.elbowB), joint(.handB)], far, width: limb)
            stroke([joint(.hip), joint(.kneeB), joint(.footB)], far, width: limb)
            stroke([joint(.shoulder), joint(.hip)], near, width: limb * 1.25)
            stroke([joint(.hip), joint(.kneeA), joint(.footA)], near, width: limb)
            stroke([joint(.shoulder), joint(.elbowA), joint(.handA)], near, width: limb)
            disc(joint(.head), radius: side * 0.058, near)

            // Ekipman
            let handA = joint(.handA), handB = joint(.handB)
            switch prop {
            case .none:
                break
            case .dumbbells:
                disc(handA, radius: limb * 1.15, propShade)
                if data.isFrontView { disc(handB, radius: limb * 1.15, propShade) }
            case .barbell:
                if data.isFrontView {
                    let reach = side * 0.1
                    let left = handA.x < handB.x ? handA : handB
                    let right = handA.x < handB.x ? handB : handA
                    let start = CGPoint(x: left.x - reach, y: left.y), end = CGPoint(x: right.x + reach, y: right.y)
                    stroke([start, end], propShade, width: limb * 0.6)
                    disc(start, radius: limb * 1.5, propShade)
                    disc(end, radius: limb * 1.5, propShade)
                } else {
                    context.stroke(
                        Path(ellipseIn: CGRect(x: handA.x - limb * 2.1, y: handA.y - limb * 2.1,
                                               width: limb * 4.2, height: limb * 4.2)),
                        with: propShade, lineWidth: limb * 0.7
                    )
                    disc(handA, radius: limb * 0.6, propShade)
                }
            case .bar:
                let reach = side * 0.06
                let left = handA.x < handB.x ? handA : handB
                let right = handA.x < handB.x ? handB : handA
                stroke([CGPoint(x: left.x - reach, y: left.y), CGPoint(x: right.x + reach, y: right.y)],
                       propShade, width: limb * 0.6)
            }
        }
        .frame(maxWidth: .infinity)
        .background(Theme.inset, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityHidden(true)
    }
}
