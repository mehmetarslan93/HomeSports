import SwiftUI

/// Hamilelikte egzersiz için güvenlik rehberi. Program oluşturucudan ve ana sayfadan açılır.
struct PrenatalSafetyView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Label(L("Bu rehber genel bilgidir, tıbbi tavsiye değildir. Sana özel durumlar için her zaman doktorunun ya da ebenin söylediği geçerlidir.",
                        "This guide is general information, not medical advice. For anything specific to you, what your doctor or midwife says always comes first."),
                      systemImage: "stethoscope")
                    .font(.subheadline)
                    .card()

                group(
                    title: L("Hemen dur ve doktorunu ara", "Stop right away and call your doctor"),
                    icon: "exclamationmark.octagon.fill", tint: .red,
                    items: PrenatalSafety.stopSigns
                )
                group(
                    title: L("Her antrenmanda", "Every workout"),
                    icon: "checkmark.seal.fill", tint: Theme.success,
                    items: PrenatalSafety.everyWorkout
                )
                group(
                    title: L("Bunlardan kaçın", "Avoid these"),
                    icon: "hand.raised.fill", tint: .orange,
                    items: PrenatalSafety.avoid
                )
            }
            .padding()
        }
        .background(Theme.background)
        .navigationTitle(L("Güvenlik Rehberi", "Safety Guide"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func group(title: String, icon: String, tint: Color, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(tint)
            ForEach(items, id: \.self) { item in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Circle().fill(tint).frame(width: 6, height: 6)
                        .alignmentGuide(.firstTextBaseline) { $0[.bottom] + 5 }
                    Text(item)
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .card()
    }
}

/// Rehber metinleri. Hesaplanan özellikler: seçili dile göre her seferinde üretilir.
enum PrenatalSafety {
    static var stopSigns: [String] {
        [
            L("Vajinal kanama ya da su gelmesi", "Vaginal bleeding or fluid leaking"),
            L("Düzenli ve ağrılı kasılmalar", "Regular, painful contractions"),
            L("Göğüs ağrısı ya da çarpıntı", "Chest pain or palpitations"),
            L("Baş dönmesi, bayılma hissi ya da geçmeyen baş ağrısı", "Dizziness, feeling faint or a headache that won't go away"),
            L("Egzersize başlamadan önce bile nefes darlığı", "Shortness of breath even before you start exercising"),
            L("Baldırda ağrı ya da tek taraflı şişlik", "Calf pain or swelling on one side"),
            L("Bebeğin hareketlerinde belirgin azalma", "A clear decrease in your baby's movements"),
            L("Dengeyi etkileyen kas güçsüzlüğü", "Muscle weakness that affects your balance")
        ]
    }

    static var everyWorkout: [String] {
        [
            L("Konuşma testi: egzersiz yaparken rahatça konuşabiliyor olmalısın. Konuşamıyorsan yavaşla.",
              "Talk test: you should be able to hold a conversation while exercising. If you can't, slow down."),
            L("Nefesini hiç tutma: zorlandığın kısımda nefes ver.", "Never hold your breath: exhale on the effort."),
            L("Öncesinde, sırasında ve sonrasında su iç.", "Drink water before, during and after."),
            L("Serin ve havadar bir yerde çalış; aşırı ısınma.", "Train somewhere cool and ventilated; don't overheat."),
            L("Yerden ve oturduğun yerden yavaş kalk.", "Get up slowly from the floor and from sitting."),
            L("Bugün yorgunsan seti azalt ya da yalnızca Hareketlilik gününü yap. Dinlenmek de programın parçası.",
              "If you are tired today, do fewer sets or just the Mobility day. Rest is part of the program.")
        ]
    }

    static var avoid: [String] {
        [
            L("İlk trimesterden sonra uzun süre sırtüstü yatmak", "Lying flat on your back for long after the first trimester"),
            L("Yüzüstü yatılan hareketler", "Exercises lying on your stomach"),
            L("Mekik, crunch ve tam plank gibi karnın ortasında kubbeleşme yapan hareketler",
              "Sit-ups, crunches and full planks, or anything that makes your belly cone down the middle"),
            L("Zıplama, ani yön değiştirme ve düşme riski olan hareketler", "Jumping, sudden changes of direction and anything with a risk of falling"),
            L("Ağır yük ve tükenişe kadar zorlanma", "Heavy loads and training to exhaustion"),
            L("Sıcak ortamda egzersiz (sıcak yoga, sauna)", "Exercising in the heat (hot yoga, sauna)"),
            L("Eklemleri sonuna kadar zorlayan esnemeler: hamilelikte bağlar gevşer", "Stretching to your limit: ligaments loosen during pregnancy")
        ]
    }
}
