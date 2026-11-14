"""Hareket simülasyonlarının tek kaynağı.

Pozlar burada tanımlanır; betik
  1) HomeSports/Core/Simulation/SimulationData.generated.swift dosyasını üretir,
  2) --preview <png> verilirse tüm pozları tek bir önizleme görseline çizer.

Koordinatlar birim karededir (x sağa, y aşağı), zemin y = 0.92.
Kullanım:  python tools/gen_simulations.py [--preview out.png]
"""
import sys
from pathlib import Path

JOINTS = ["head", "shoulder", "hip", "elbowA", "handA", "elbowB", "handB",
          "kneeA", "footA", "kneeB", "footB"]
GROUND = 0.92


def side(head, sh, hip, elbow, hand, knee, foot, knee2=None, foot2=None, elbow2=None, hand2=None):
    """Yandan görünüm; B uzuvları verilmezse A ile üst üste biner."""
    return dict(head=head, shoulder=sh, hip=hip, elbowA=elbow, handA=hand,
                elbowB=elbow2 or elbow, handB=hand2 or hand,
                kneeA=knee, footA=foot, kneeB=knee2 or knee, footB=foot2 or foot)


def front(head, sh, hip, elbow, hand, knee, foot):
    """Önden görünüm; sol taraf verilir, sağ taraf x = 0.5 eksenine göre aynalanır."""
    m = lambda p: (round(1 - p[0], 3), p[1])
    return dict(head=head, shoulder=sh, hip=hip, elbowA=elbow, handA=hand,
                elbowB=m(elbow), handB=m(hand), kneeA=knee, footA=foot,
                kneeB=m(knee), footB=m(foot))


def stand_side(elbow, hand, dy=0.0, foot=(0.50, 0.92)):
    return side(head=(0.50, 0.20 + dy), sh=(0.50, 0.33 + dy), hip=(0.50, 0.57 + dy),
                elbow=(elbow[0], elbow[1] + dy), hand=(hand[0], hand[1] + dy),
                knee=(0.50, 0.75 + dy), foot=foot)


def stand_front(elbow, hand):
    return front(head=(0.50, 0.22), sh=(0.50, 0.34), hip=(0.50, 0.58),
                 elbow=elbow, hand=hand, knee=(0.45, 0.75), foot=(0.43, 0.92))


# view: "side" | "front";  hands_bar: eller arasına çubuk çiz (pulldown)
SIMS = {}


def sim(name, view, stretched, contracted, scenery=(), dots=()):
    SIMS[name] = dict(view=view, s=stretched, c=contracted, scenery=list(scenery), dots=list(dots))


FLAT_BENCH = [((0.16, 0.665), (0.64, 0.665), 3), ((0.24, 0.68), (0.24, 0.92), 1), ((0.58, 0.68), (0.58, 0.92), 1)]

sim("benchPress", "side",
    side((0.22, 0.58), (0.32, 0.60), (0.58, 0.60), (0.34, 0.72), (0.34, 0.54), (0.72, 0.62), (0.76, 0.92)),
    side((0.22, 0.58), (0.32, 0.60), (0.58, 0.60), (0.33, 0.43), (0.33, 0.26), (0.72, 0.62), (0.76, 0.92)),
    FLAT_BENCH)

sim("floorPress", "side",
    side((0.20, 0.83), (0.30, 0.86), (0.56, 0.86), (0.34, 0.90), (0.34, 0.72), (0.70, 0.70), (0.80, 0.92)),
    side((0.20, 0.83), (0.30, 0.86), (0.56, 0.86), (0.32, 0.70), (0.32, 0.54), (0.70, 0.70), (0.80, 0.92)))

sim("pushUp", "side",
    side((0.21, 0.80), (0.30, 0.83), (0.56, 0.85), (0.41, 0.74), (0.30, 0.92), (0.72, 0.88), (0.88, 0.90)),
    side((0.21, 0.57), (0.30, 0.62), (0.56, 0.72), (0.30, 0.77), (0.30, 0.92), (0.72, 0.81), (0.88, 0.90)))

sim("declinePushUp", "side",
    side((0.19, 0.82), (0.28, 0.84), (0.56, 0.76), (0.39, 0.75), (0.28, 0.92), (0.72, 0.72), (0.88, 0.69)),
    side((0.19, 0.59), (0.28, 0.62), (0.56, 0.65), (0.28, 0.77), (0.28, 0.92), (0.72, 0.67), (0.88, 0.69)),
    [((0.82, 0.715), (0.96, 0.715), 3), ((0.84, 0.73), (0.84, 0.92), 1), ((0.94, 0.73), (0.94, 0.92), 1)])

sim("pikePushUp", "side",
    side((0.26, 0.84), (0.33, 0.78), (0.57, 0.42), (0.42, 0.80), (0.30, 0.92), (0.68, 0.66), (0.78, 0.92)),
    side((0.30, 0.69), (0.35, 0.60), (0.58, 0.34), (0.32, 0.76), (0.30, 0.92), (0.68, 0.62), (0.78, 0.92)))

sim("inclinePress", "side",
    side((0.28, 0.36), (0.36, 0.46), (0.56, 0.68), (0.42, 0.60), (0.46, 0.44), (0.72, 0.68), (0.76, 0.92)),
    side((0.28, 0.36), (0.36, 0.46), (0.56, 0.68), (0.43, 0.32), (0.47, 0.16), (0.72, 0.68), (0.76, 0.92)),
    [((0.27, 0.46), (0.54, 0.745), 3), ((0.54, 0.745), (0.68, 0.745), 3),
     ((0.56, 0.76), (0.56, 0.92), 1), ((0.34, 0.56), (0.34, 0.92), 1)])

sim("flyLying", "front",
    front((0.50, 0.58), (0.50, 0.66), (0.50, 0.68), (0.30, 0.68), (0.14, 0.62), (0.38, 0.66), (0.34, 0.92)),
    front((0.50, 0.58), (0.50, 0.66), (0.50, 0.68), (0.42, 0.46), (0.47, 0.30), (0.38, 0.66), (0.34, 0.92)),
    [((0.42, 0.71), (0.58, 0.71), 3), ((0.50, 0.73), (0.50, 0.92), 1)])

sim("flyStanding", "front",
    stand_front((0.31, 0.38), (0.14, 0.34)),
    stand_front((0.39, 0.46), (0.48, 0.52)))

sim("overheadPress", "front",
    stand_front((0.33, 0.46), (0.34, 0.30)),
    stand_front((0.38, 0.20), (0.40, 0.06)))

sim("lateralRaise", "front",
    stand_front((0.42, 0.47), (0.40, 0.60)),
    stand_front((0.32, 0.36), (0.15, 0.34)))

sim("reverseFly", "front",
    front((0.50, 0.36), (0.50, 0.44), (0.50, 0.56), (0.46, 0.58), (0.47, 0.70), (0.44, 0.74), (0.42, 0.92)),
    front((0.50, 0.36), (0.50, 0.44), (0.50, 0.56), (0.32, 0.46), (0.15, 0.42), (0.44, 0.74), (0.42, 0.92)))

sim("tricepsOverhead", "side",
    stand_side((0.52, 0.16), (0.42, 0.24), dy=0.06),
    stand_side((0.52, 0.16), (0.53, 0.02), dy=0.06))

sim("pushdown", "side",
    stand_side((0.52, 0.48), (0.62, 0.38)),
    stand_side((0.52, 0.48), (0.56, 0.62)),
    [((0.78, 0.06), (0.78, 0.92), 2), ((0.62, 0.06), (0.78, 0.06), 2)])

sim("dip", "side",
    side((0.46, 0.40), (0.45, 0.52), (0.50, 0.76), (0.36, 0.52), (0.42, 0.62), (0.66, 0.82), (0.82, 0.92)),
    side((0.45, 0.26), (0.44, 0.38), (0.50, 0.62), (0.42, 0.50), (0.42, 0.62), (0.66, 0.76), (0.82, 0.92)),
    [((0.26, 0.635), (0.44, 0.635), 3), ((0.28, 0.65), (0.28, 0.92), 1), ((0.42, 0.65), (0.42, 0.92), 1)])

sim("pullUp", "front",
    front((0.50, 0.27), (0.50, 0.38), (0.50, 0.60), (0.38, 0.24), (0.36, 0.10), (0.47, 0.74), (0.47, 0.86)),
    front((0.50, 0.06), (0.50, 0.20), (0.50, 0.42), (0.30, 0.26), (0.36, 0.10), (0.47, 0.56), (0.47, 0.68)),
    [((0.18, 0.10), (0.82, 0.10), 2)])

sim("pulldown", "front",
    front((0.50, 0.27), (0.50, 0.38), (0.50, 0.62), (0.36, 0.22), (0.30, 0.10), (0.42, 0.66), (0.40, 0.92)),
    front((0.50, 0.27), (0.50, 0.38), (0.50, 0.62), (0.30, 0.50), (0.36, 0.34), (0.42, 0.66), (0.40, 0.92)),
    [((0.38, 0.665), (0.62, 0.665), 3), ((0.50, 0.68), (0.50, 0.92), 1)])

sim("row", "side",
    side((0.66, 0.36), (0.60, 0.44), (0.40, 0.52), (0.60, 0.58), (0.60, 0.72), (0.44, 0.72), (0.42, 0.92)),
    side((0.66, 0.36), (0.60, 0.44), (0.40, 0.52), (0.50, 0.42), (0.56, 0.54), (0.44, 0.72), (0.42, 0.92)))

sim("curl", "side",
    stand_side((0.51, 0.47), (0.52, 0.61)),
    stand_side((0.51, 0.47), (0.57, 0.36)))

sim("squat", "side",
    side((0.53, 0.38), (0.50, 0.50), (0.40, 0.72), (0.56, 0.60), (0.60, 0.52), (0.58, 0.70), (0.50, 0.92)),
    stand_side((0.54, 0.44), (0.57, 0.36)))

sim("lunge", "side",
    side((0.50, 0.32), (0.50, 0.45), (0.50, 0.69), (0.50, 0.58), (0.50, 0.71), (0.64, 0.72), (0.62, 0.92),
         knee2=(0.44, 0.88), foot2=(0.30, 0.90)),
    side((0.50, 0.20), (0.50, 0.33), (0.50, 0.57), (0.50, 0.46), (0.50, 0.59), (0.60, 0.74), (0.62, 0.92),
         knee2=(0.42, 0.76), foot2=(0.30, 0.90)))

sim("hinge", "side",
    side((0.72, 0.42), (0.64, 0.48), (0.42, 0.56), (0.64, 0.60), (0.62, 0.72), (0.48, 0.74), (0.50, 0.92)),
    stand_side((0.51, 0.46), (0.52, 0.59)))

sim("hipThrust", "side",
    side((0.24, 0.56), (0.30, 0.66), (0.48, 0.84), (0.38, 0.74), (0.46, 0.80), (0.66, 0.66), (0.70, 0.92)),
    side((0.22, 0.58), (0.30, 0.64), (0.50, 0.64), (0.40, 0.64), (0.50, 0.62), (0.68, 0.64), (0.70, 0.92)),
    [((0.12, 0.695), (0.32, 0.695), 3), ((0.14, 0.71), (0.14, 0.92), 1), ((0.30, 0.71), (0.30, 0.92), 1)])

sim("gluteBridge", "side",
    side((0.18, 0.86), (0.28, 0.88), (0.50, 0.86), (0.36, 0.90), (0.44, 0.90), (0.66, 0.68), (0.72, 0.92),
         knee2=(0.62, 0.66), foot2=(0.78, 0.56)),
    side((0.18, 0.86), (0.28, 0.88), (0.50, 0.70), (0.36, 0.90), (0.44, 0.90), (0.66, 0.64), (0.72, 0.92),
         knee2=(0.64, 0.52), foot2=(0.80, 0.44)))

sim("legCurl", "side",
    side((0.20, 0.60), (0.28, 0.65), (0.52, 0.65), (0.30, 0.76), (0.22, 0.74), (0.70, 0.67), (0.88, 0.67)),
    side((0.20, 0.60), (0.28, 0.65), (0.52, 0.65), (0.30, 0.76), (0.22, 0.74), (0.70, 0.67), (0.74, 0.48)),
    [((0.16, 0.705), (0.74, 0.705), 3), ((0.24, 0.72), (0.24, 0.92), 1), ((0.66, 0.72), (0.66, 0.92), 1)])

sim("slidingCurl", "side",
    side((0.16, 0.86), (0.26, 0.88), (0.46, 0.80), (0.34, 0.90), (0.42, 0.90), (0.64, 0.84), (0.84, 0.90)),
    side((0.16, 0.86), (0.26, 0.88), (0.46, 0.74), (0.34, 0.90), (0.42, 0.90), (0.60, 0.62), (0.66, 0.90)))

sim("calfRaise", "side",
    stand_side((0.51, 0.46), (0.52, 0.59), dy=-0.02, foot=(0.50, 0.87)),
    stand_side((0.51, 0.46), (0.52, 0.59), dy=-0.08, foot=(0.52, 0.86)),
    [((0.42, 0.895), (0.56, 0.895), 3)])

sim("crunch", "side",
    side((0.18, 0.86), (0.28, 0.88), (0.52, 0.88), (0.24, 0.80), (0.20, 0.84), (0.66, 0.68), (0.76, 0.92)),
    side((0.26, 0.66), (0.32, 0.76), (0.52, 0.88), (0.32, 0.66), (0.27, 0.68), (0.66, 0.68), (0.76, 0.92)))

sim("reverseCrunch", "side",
    side((0.18, 0.86), (0.28, 0.88), (0.52, 0.88), (0.36, 0.90), (0.44, 0.90), (0.60, 0.66), (0.74, 0.68)),
    side((0.18, 0.86), (0.28, 0.88), (0.48, 0.80), (0.36, 0.90), (0.44, 0.90), (0.40, 0.62), (0.52, 0.54)))

sim("hangingKneeRaise", "side",
    side((0.53, 0.23), (0.50, 0.32), (0.50, 0.58), (0.50, 0.20), (0.50, 0.08), (0.50, 0.74), (0.50, 0.88)),
    side((0.53, 0.23), (0.50, 0.32), (0.49, 0.57), (0.50, 0.20), (0.50, 0.08), (0.64, 0.50), (0.62, 0.66)),
    dots=[(0.50, 0.08)])

sim("superman", "side",
    side((0.66, 0.84), (0.58, 0.87), (0.36, 0.88), (0.70, 0.88), (0.82, 0.88), (0.24, 0.88), (0.12, 0.88)),
    side((0.67, 0.76), (0.58, 0.82), (0.36, 0.88), (0.52, 0.78), (0.62, 0.74), (0.24, 0.86), (0.12, 0.82)))


# ---------------------------------------------------------------- Swift çıktısı

def swift_points(pose):
    return ", ".join(f"P({pose[j][0]:.3f}, {pose[j][1]:.3f})" for j in JOINTS)


def emit_swift(path: Path):
    out = [
        "// GENERATED by tools/gen_simulations.py — elle düzenleme; betiği değiştirip yeniden üret.",
        "import CoreGraphics",
        "",
        "private func P(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }",
        "",
        "extension SimulationKind {",
        "    /// Eklem sırası `SimulationJoint.allCases` ile aynıdır.",
        "    var data: SimulationData {",
        "        switch self {",
    ]
    for name, s in SIMS.items():
        scenery = ", ".join(
            f"SimulationSegment(from: P({a[0]:.3f}, {a[1]:.3f}), to: P({b[0]:.3f}, {b[1]:.3f}), weight: {w})"
            for a, b, w in s["scenery"])
        dots = ", ".join(f"P({d[0]:.3f}, {d[1]:.3f})" for d in s["dots"])
        out += [
            f"        case .{name}:",
            "            return SimulationData(",
            f"                isFrontView: {'true' if s['view'] == 'front' else 'false'},",
            f"                stretched: [{swift_points(s['s'])}],",
            f"                contracted: [{swift_points(s['c'])}],",
            f"                scenery: [{scenery}],",
            f"                anchors: [{dots}]",
            "            )",
        ]
    out += ["        }", "    }", "}", ""]
    path.write_text("\n".join(out), encoding="utf-8")


# ---------------------------------------------------------------- Önizleme

def preview(path: Path):
    from PIL import Image, ImageDraw
    cell, cols = 220, 6
    frames = [("gerilmiş", 0.0), ("ara", 0.5), ("kasılmış", 1.0)]
    names = list(SIMS)
    tiles = [(n, f) for n in names for f in frames]
    rows = (len(tiles) + cols - 1) // cols
    img = Image.new("RGB", (cols * cell, rows * cell), (18, 18, 22))
    d = ImageDraw.Draw(img)

    def lerp(a, b, t):
        return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)

    for i, (name, (label, t)) in enumerate(tiles):
        ox, oy = (i % cols) * cell, (i // cols) * cell
        s = SIMS[name]
        pose = {j: lerp(s["s"][j], s["c"][j], t) for j in JOINTS}
        px = lambda p: (ox + p[0] * cell, oy + p[1] * cell)
        d.rectangle([ox, oy, ox + cell - 1, oy + cell - 1], outline=(50, 50, 60))
        d.line([px((0.04, GROUND)), px((0.96, GROUND))], fill=(70, 70, 80), width=2)
        for a, b, w in s["scenery"]:
            d.line([px(a), px(b)], fill=(110, 110, 125), width=2 + w * 2)
        for dot in s["dots"]:
            x, y = px(dot)
            d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=(110, 110, 125))
        far, near = (120, 120, 135), (240, 240, 245)
        for chain, col in ((["shoulder", "elbowB", "handB"], far), (["hip", "kneeB", "footB"], far),
                           (["shoulder", "hip"], near),
                           (["shoulder", "elbowA", "handA"], near), (["hip", "kneeA", "footA"], near)):
            d.line([px(pose[j]) for j in chain], fill=col, width=6, joint="curve")
        hx, hy = px(pose["head"])
        r = 0.06 * cell
        d.ellipse([hx - r, hy - r, hx + r, hy + r], fill=near)
        for h in ("handA", "handB"):
            x, y = px(pose[h])
            d.ellipse([x - 6, y - 6, x + 6, y + 6], fill=(255, 110, 60))
        d.text((ox + 6, oy + 4), f"{name} · {label}", fill=(255, 150, 90))
    img.save(path)


if __name__ == "__main__":
    root = Path(__file__).resolve().parent.parent
    emit_swift(root / "HomeSports" / "Core" / "Simulation" / "SimulationData.generated.swift")
    if "--preview" in sys.argv:
        preview(Path(sys.argv[sys.argv.index("--preview") + 1]))
    print(f"{len(SIMS)} simülasyon üretildi")
