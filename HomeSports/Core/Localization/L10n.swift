import Foundation
import Observation

enum AppLanguage: String, CaseIterable, Identifiable {
    case tr, en

    var id: String { rawValue }
    var displayName: String { self == .tr ? "Türkçe" : "English" }
    var flag: String { self == .tr ? "🇹🇷" : "🇬🇧" }
    var locale: Locale { Locale(identifier: self == .tr ? "tr_TR" : "en_GB") }

    /// Cihaz dili Türkçe ise Türkçe, değilse İngilizce.
    static var deviceDefault: AppLanguage {
        Locale.preferredLanguages.first?.hasPrefix("tr") == true ? .tr : .en
    }
}

/// Uygulama içi dil seçimi. `@Observable` olduğu için `L(...)` çağıran her SwiftUI gövdesi
/// dil değişince kendiliğinden yeniden çizilir; uygulamayı yeniden başlatmak gerekmez.
@Observable
final class LanguageStore {
    static let shared = LanguageStore()
    /// `-appLanguage tr` başlatma argümanı da bu anahtarı ezer (UI testleri bunu kullanır).
    static let storageKey = "appLanguage"

    private(set) var language: AppLanguage

    private init() {
        language = UserDefaults.standard.string(forKey: Self.storageKey)
            .flatMap(AppLanguage.init(rawValue:)) ?? .deviceDefault
    }

    func select(_ newValue: AppLanguage) {
        guard newValue != language else { return }
        language = newValue
        UserDefaults.standard.set(newValue.rawValue, forKey: Self.storageKey)
    }
}

/// İki dilli metin. Çeviriler çağrı noktasında yan yana durur; eksik çeviri derleme hatasıdır.
func L(_ tr: String, _ en: String) -> String {
    LanguageStore.shared.language == .tr ? tr : en
}

enum L10n {
    static var language: AppLanguage { LanguageStore.shared.language }
    static var locale: Locale { language.locale }
}

extension Date {
    /// Cihaz diline değil, uygulamada seçilen dile göre biçimlendirir.
    func localized(date: Date.FormatStyle.DateStyle, time: Date.FormatStyle.TimeStyle) -> String {
        formatted(Date.FormatStyle(date: date, time: time).locale(L10n.locale))
    }
}
