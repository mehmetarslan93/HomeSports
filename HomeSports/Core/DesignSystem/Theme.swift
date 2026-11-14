import SwiftUI

enum Theme {
    static let accent = Color(red: 1.0, green: 0.45, blue: 0.2)
    static let accentSecondary = Color(red: 1.0, green: 0.2, blue: 0.42)
    static let success = Color(red: 0.16, green: 0.76, blue: 0.45)
    static let successSecondary = Color(red: 0.05, green: 0.6, blue: 0.62)
    /// Dinlenme / yavaş iniş gibi "sakin" durumların rengi.
    static let calm = Color(red: 0.25, green: 0.62, blue: 1.0)
    static let background = Color(.systemGroupedBackground)
    static let card = Color(.secondarySystemGroupedBackground)
    /// Kart içindeki gömülü alanlar (animasyon tuvali, sayaç butonları).
    static let inset = Color(.tertiarySystemFill)
    static let cornerRadius: CGFloat = 22

    static let accentGradient = LinearGradient(
        colors: [accent, accentSecondary], startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let successGradient = LinearGradient(
        colors: [success, successSecondary], startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let neutralGradient = LinearGradient(
        colors: [Color(.systemGray), Color(.systemGray2)], startPoint: .topLeading, endPoint: .bottomTrailing
    )
}

// MARK: - Kartlar

private struct CardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
            }
    }
}

/// Ana eylem kartı: hafif vurgu rengi ışıması ve gradyan çerçeve.
private struct HeroCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Theme.cornerRadius + 4, style: .continuous)
        content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                shape.fill(Theme.card)
                shape.fill(
                    LinearGradient(colors: [Theme.accent.opacity(0.22), Theme.accentSecondary.opacity(0.04)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                )
            }
            .overlay { shape.strokeBorder(Theme.accentGradient.opacity(0.45), lineWidth: 1.5) }
    }
}

extension View {
    func card() -> some View { modifier(CardModifier()) }
    func heroCard() -> some View { modifier(HeroCardModifier()) }
}

/// Kart üstü küçük büyük harfli etiket.
struct Eyebrow: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.caption.weight(.heavy))
            .tracking(0.8)
            .foregroundStyle(Theme.accentGradient)
    }
}

// MARK: - Butonlar

/// Terli/titrek elle bile kaçmayacak büyük birincil buton: gradyan, ışıma ve yaylı basış.
struct PrimaryButtonStyle: ButtonStyle {
    enum Kind { case accent, success, neutral }
    var kind: Kind = .accent

    func makeBody(configuration: Configuration) -> some View {
        PrimaryButtonBody(configuration: configuration, kind: kind)
    }
}

private struct PrimaryButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let kind: PrimaryButtonStyle.Kind
    @Environment(\.isEnabled) private var isEnabled

    private var gradient: LinearGradient {
        switch kind {
        case .accent: Theme.accentGradient
        case .success: Theme.successGradient
        case .neutral: Theme.neutralGradient
        }
    }

    private var glow: Color {
        switch kind {
        case .accent: Theme.accentSecondary
        case .success: Theme.success
        case .neutral: .clear
        }
    }

    var body: some View {
        let pressed = configuration.isPressed
        let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)

        configuration.label
            .font(.title3.weight(.heavy))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background {
                shape.fill(gradient)
                // Üst kenarda cam parlaması
                shape.fill(LinearGradient(colors: [Color.white.opacity(0.28), Color.clear], startPoint: .top, endPoint: .center))
            }
            .overlay { shape.strokeBorder(Color.white.opacity(0.22), lineWidth: 1) }
            .shadow(color: glow.opacity(isEnabled ? (pressed ? 0.2 : 0.45) : 0), radius: pressed ? 6 : 14, y: pressed ? 2 : 8)
            .scaleEffect(pressed ? 0.965 : 1)
            .saturation(isEnabled ? 1 : 0.15)
            .opacity(isEnabled ? 1 : 0.5)
            .animation(.spring(response: 0.26, dampingFraction: 0.62), value: pressed)
            .contentShape(shape)
    }
}

/// İkincil eylemler: vurgu renginde yumuşak dolgulu buton.
struct SecondaryButtonStyle: ButtonStyle {
    var tint: Color = Theme.accent
    var minHeight: CGFloat = 50

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        configuration.label
            .font(.headline)
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity, minHeight: minHeight)
            .background(tint.opacity(configuration.isPressed ? 0.26 : 0.14), in: shape)
            .overlay { shape.strokeBorder(tint.opacity(0.35), lineWidth: 1) }
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.26, dampingFraction: 0.65), value: configuration.isPressed)
            .contentShape(shape)
    }
}

/// Küçük hap buton (oynat/duraklat, +15 sn gibi).
struct PillButtonStyle: ButtonStyle {
    var filled = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.bold))
            .foregroundStyle(filled ? .white : Theme.accent)
            .padding(.horizontal, 16)
            .frame(minHeight: 40)
            .background {
                if filled {
                    Capsule().fill(Theme.accentGradient)
                } else {
                    Capsule().fill(Theme.accent.opacity(configuration.isPressed ? 0.28 : 0.15))
                }
            }
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.24, dampingFraction: 0.6), value: configuration.isPressed)
            .contentShape(Capsule())
    }
}

/// Kendi görünümünü çizen butonlar için yalnızca yaylı basış efekti.
struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.24, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// Segmentli seçici yerine kullanılan, daha büyük dokunma alanlı hap seçici.
struct ChipPicker<Value: Hashable>: View {
    struct Option {
        let value: Value
        let title: String
    }

    let options: [Option]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                let isSelected = option.value == selection
                Button {
                    withAnimation(.snappy(duration: 0.2)) { selection = option.value }
                } label: {
                    Text(option.title)
                        .font(.subheadline.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .foregroundStyle(isSelected ? Color.white : Color.primary)
                        .background {
                            if isSelected {
                                Capsule().fill(Theme.accentGradient)
                                    .shadow(color: Theme.accentSecondary.opacity(0.35), radius: 8, y: 4)
                            } else {
                                Capsule().fill(Theme.card)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(PressableStyle())
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}

// MARK: - Biçimlendirme

extension Double {
    /// 10.0 -> "10", 12.5 -> "12.5"
    var kgText: String {
        truncatingRemainder(dividingBy: 1) == 0 ? String(Int(self)) : String(format: "%.1f", self)
    }
}

extension TimeInterval {
    var durationText: String {
        let minutes = Int(self) / 60
        let hour = L("sa", "h"), minute = L("dk", "min")
        return minutes >= 60 ? "\(minutes / 60) \(hour) \(minutes % 60) \(minute)" : "\(minutes) \(minute)"
    }
}

enum SetFormat {
    /// "10 kg × 12" ya da yüksüz hareketlerde "12 tekrar".
    static func text(weight: Double, reps: Int) -> String {
        weight > 0 ? "\(weight.kgText) kg × \(reps)" : "\(reps) \(L("tekrar", "reps"))"
    }
}
