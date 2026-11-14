import SwiftUI

/// Dil seçici. Onboarding ekranında ve ayarlarda aynı bileşen kullanılır.
struct LanguagePicker: View {
    var body: some View {
        ChipPicker<AppLanguage>(
            options: AppLanguage.allCases.map {
                ChipPicker<AppLanguage>.Option(value: $0, title: "\($0.flag)  \($0.displayName)")
            },
            selection: Binding(
                get: { LanguageStore.shared.language },
                set: { LanguageStore.shared.select($0) }
            )
        )
    }
}

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 12) {
                        Label(L("Dil", "Language"), systemImage: "globe")
                            .font(.headline)
                        LanguagePicker()
                        Text(L("Arayüz, hareket adları ve talimatlar seçtiğin dilde gösterilir. Değişiklik anında uygulanır.",
                               "The interface, exercise names and instructions are shown in the language you choose. The change applies instantly."))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .card()

                    VStack(alignment: .leading, spacing: 10) {
                        Label(L("Hakkında", "About"), systemImage: "info.circle")
                            .font(.headline)
                        LabeledContent(L("Sürüm", "Version"), value: version)
                        LabeledContent(L("Veriler", "Data"), value: L("Sadece bu cihazda", "On this device only"))
                    }
                    .font(.subheadline)
                    .card()
                }
                .padding()
            }
            .background(Theme.background)
            .navigationTitle(L("Ayarlar", "Settings"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Kapat", "Close")) { dismiss() }
                }
            }
        }
    }
}
