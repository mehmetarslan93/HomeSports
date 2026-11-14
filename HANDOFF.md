# HomeSports — Devir Dosyası (Mac'te telefona kurulum için)

Bu dosya, projeyi Windows'ta geliştirmiş olan oturumun bıraktığı tam durum özetidir.
Amaç: **Mac'te projeyi çekip iPhone 16 Pro Max ve iPhone 13'e kurmak.**
Bu dosyayı Mac'teki Claude Code'a verirsen "Hızlı Başlangıç" bölümünden devam edebilir.

---

## 1. Proje nedir?

Kişisel kullanım için (App Store'a çıkmayacak) bir **ev/spor salonu antrenman takip ve program oluşturma** uygulaması.

- Platform: iOS 17+, yalnızca iPhone, yalnızca dikey, SwiftUI + SwiftData, Swift 5.9
- Mimari: MVVM, modüler klasör yapısı, saf değer tipleriyle test edilebilir servisler
- Veriler yalnızca cihazda (SwiftData). Sunucu, hesap, ağ bağlantısı yok.
- Diller: Türkçe (temel) ve İngilizce, uygulama içinden anında değişir
- Karanlık mod destekli (sistem renkleri); çentikli iPhone 13 ve Dynamic Island'lı 16 Pro Max için uyumlu
- Kullanıcının ekipmanı: ayarlanabilir sehpa (Kochler), 20 kg dambıl seti (Domyos), barfiks barı, bench.
  Program üreticisi seçilen ekipmanda olmayan hiçbir hareketi önermez; ekipman yoksa vücut ağırlığına düşer.

## 2. Özellikler

| Özellik | Nerede |
|---|---|
| **Kişiler**: her kişinin kendi programı, geçmişi ve ağırlıkları; ana sayfada avatarlarla geçiş, uzun basınca düzenle/sil | `Core/Services/People.swift`, `Features/Dashboard` (`PeopleBar`) |
| Adım adım program oluşturucu (isim, tür, hafta, konum, ekipman, deneyim, gün, onay, özet; bölünme otomatik) | `Features/ProgramBuilder` |
| **Hareket videoları**: her hareket için uygulama içinde oynayan YouTube videosu ve listelerde küçük resim | `Features/Video`, `Core/Data/ExerciseVideos.swift` (ÜRETİLMİŞ) |
| Dinamik program üretimi (Full Body / Upper-Lower / PPL, ekipmana göre) | `Core/Services/ProgramGenerator.swift` |
| Ana sayfa (sıradaki antrenman, hafta özeti, hafta serisi) | `Features/Dashboard` |
| Antrenman takibi (büyük +/- butonlar, set tamamla, dinlenme sayacı, haptik, ekran kapanmaz) | `Features/Workout` |
| Egzersiz kütüphanesi: 59 hareket, adım adım talimat, ipuçları, YouTube arama bağlantısı | `Features/Library`, `Core/Data` |
| Hareket simülasyonu (çöp adam): **arayüzden kaldırıldı**, yerini videolar aldı; kod ve testleri duruyor | `Core/Simulation`, `Features/Simulation` |
| **İlerleme sekmesi**: haftalık hacim, kas dengesi, rekorlar, otomatik 1TM (Epley) | `Features/Insights`, `Core/Services/ProgressAnalytics.swift` |
| **İlerleme simülatörü**: double progression'ı 4–52 hafta ileri sarar, ekipman sınırında tıkanma haftasını söyler | `Core/Services/ProgressionSimulator.swift` |
| Geçmiş (antrenman listesi ve detay, silme) | `Features/History` |
| Ayarlar / dil seçimi | `Features/Settings` |
| **Hamilelik programı**: trimestere göre güvenli hareketler, pilates topu desteği, gebelik haftası kartı, güvenlik rehberi | `Core/Data/PrenatalCatalog.swift`, `Features/Prenatal`, `ProgramGenerator.generatePrenatal` |

## 3. Klasör yapısı

```
HomeSports/
├─ project.yml                  # XcodeGen tanımı (.xcodeproj repoda YOK, üretilir)
├─ HomeSports/
│  ├─ App/                      # HomeSportsApp, RootView (tab'lar), AppRouter (aktif antrenman)
│  ├─ Core/
│  │  ├─ Data/                  # ExerciseCatalog (TR, temel), ExerciseCatalogEN (İngilizce çeviriler)
│  │  ├─ DesignSystem/          # Theme: renkler, gradyan, buton stilleri, ChipPicker
│  │  ├─ Localization/          # L10n: L("tr","en") yardımcı + LanguageStore
│  │  ├─ Models/                # Enums, Exercise, PersistenceModels (SwiftData @Model'lar)
│  │  ├─ Services/              # ProgramGenerator, ProgramRepository, WorkoutSessionService,
│  │  │                         # ProgressAnalytics, ProgressionSimulator
│  │  └─ Simulation/            # SimulationKind + SimulationData.generated.swift (ÜRETİLMİŞ DOSYA)
│  └─ Features/                 # Dashboard, History, Insights, Library, Program,
│                               # ProgramBuilder, Settings, Simulation, Workout
├─ HomeSportsTests/             # 47 birim testi
├─ HomeSportsUITests/           # ScreenshotTests: tüm akışı gezip PNG üretir
├─ tools/gen_simulations.py     # Simülasyon pozlarının TEK KAYNAĞI
└─ .github/workflows/           # build.yml (IPA), screenshots.yml (ekran görüntüleri)
```

## 4. Hızlı Başlangıç (Mac)

Gereksinimler: Xcode 16+ (iOS 17+ SDK), Homebrew, USB kablo, bir Apple ID.

```bash
git clone https://github.com/mehmetarslan93/HomeSports.git
cd HomeSports
brew install xcodegen        # Homebrew yoksa: github.com/yonaskolb/XcodeGen/releases → xcodegen.zip içindeki bin/xcodegen
xcodegen generate            # HomeSports.xcodeproj üretir
open HomeSports.xcodeproj
```

### 4.1 Önce simülatörde dene (imzalama gerekmez)

Xcode'da şema: **HomeSports**, hedef: herhangi bir iPhone simülatörü (ör. iPhone 16 Pro Max) → **Cmd+R**.

### 4.2 Gerçek telefona kurulum (Xcode ile, en kolay yol)

1. iPhone'u USB ile bağla, telefonda **"Bu bilgisayara güven"** de.
2. Telefonda **Ayarlar → Gizlilik ve Güvenlik → Geliştirici Modu**'nu aç (telefon yeniden başlar, açılışta onayla).
3. Xcode → **Settings → Accounts** → Apple ID'ni ekle (ücretsiz hesap yeterli).
4. Sol panelde proje (HomeSports) → target **HomeSports** → **Signing & Capabilities**:
   - "Automatically manage signing" açık kalsın
   - **Team**: kendi Apple ID'ni seç
   - **Bundle Identifier**'ı benzersiz yap, ör. `com.<soyisim>.homesports`.
     (`com.example.homesports` başkasınca alınmış olabilir; ücretsiz hesapta çakışma hatası verir.)
5. Üstteki hedef olarak **telefonunu** seç → **Cmd+R**.
6. İlk açılışta "Güvenilmeyen geliştirici" uyarısı çıkarsa: telefonda **Ayarlar → Genel → VPN ve Aygıt Yönetimi** → Apple ID'ne dokun → **Güven**.
7. İkinci telefon için 1–6'yı tekrarla (hedef cihazı değiştirmek yeterli; imza ayarı aynı).

> **Kalıcı yapmak için:** imzalama ayarını `project.yml`'e yaz ki `xcodegen generate` her seferinde silmesin:
> ```yaml
> settings:
>   base:
>     DEVELOPMENT_TEAM: ABCDE12345        # Xcode > Accounts'ta görünen Team ID
>     PRODUCT_BUNDLE_IDENTIFIER: com.soyisim.homesports
> ```
> (`PRODUCT_BUNDLE_IDENTIFIER` target'ın `settings.base` altındadır; `project.yml` içinde mevcut satırı değiştir.)
> Sonra tekrar `xcodegen generate`.

### 4.3 Komut satırından kurulum (Claude Code için)

```bash
xcrun devicectl list devices                 # telefonun UDID/ad bilgisi
xcodebuild -project HomeSports.xcodeproj -scheme HomeSports \
  -configuration Debug -destination "id=<UDID>" \
  -allowProvisioningUpdates DEVELOPMENT_TEAM=<TEAM_ID> \
  PRODUCT_BUNDLE_IDENTIFIER=com.soyisim.homesports build
# derlenen .app'i kur ve aç:
xcrun devicectl device install app --device <UDID> \
  "$(find ~/Library/Developer/Xcode/DerivedData -path '*Debug-iphoneos/HomeSports.app' -maxdepth 6 | head -1)"
xcrun devicectl device process launch --device <UDID> com.soyisim.homesports
```

### 4.4 Ücretsiz Apple ID sınırları

- İmza **7 gün** geçerli. Süre dolunca uygulama açılmaz; Xcode'dan tekrar Cmd+R yapmak yeterli, **veriler silinmez** (aynı bundle ID ve aynı imzayla üstüne kurulursa).
- Aynı anda en fazla 3 geliştirici uygulaması, haftada sınırlı sayıda yeni App ID.
- Ücretli Developer hesabı (99 $/yıl) olursa imza 1 yıl ve TestFlight kullanılabilir. Şu an gerekli değil.

## 5. Windows'tan IPA yolu (ve neden takıldı)

CI (`.github/workflows/build.yml`) imzasız IPA üretir (`CODE_SIGNING_ALLOWED=NO`), `main`'e her push'ta ve elle çalıştırılabilir:
`gh workflow run "Build IPA" --ref main`. Artifact adı `HomeSports-ipa`.
Windows'ta bu IPA Sideloadly ile imzalanıp kurulacaktı ama **Apple ID girişi yapılamadı** (hata mesajı bilinmiyor).
Mac'in olduğu için bu yol artık gereksiz; Xcode ile doğrudan kurulum (bölüm 4) daha güvenilir.

## 6. Teknik kararlar (değiştirirken bilmen gerekenler)

- **Dil sistemi:** `.strings` dosyası yok. `L("Türkçe", "English")` çağrı noktasında iki dili yan yana tutar. `LanguageStore` (`@Observable`) seçimi `UserDefaults["appLanguage"]` anahtarında saklar; `-appLanguage tr` başlatma argümanı da bunu ezer (UI testleri kullanır). Yeni dil eklemek için `AppLanguage` enum'una değer ve `ExerciseTranslations`'a yeni sözlük gerekir; `L()` iki dilli olduğu için üçüncü dilde imzası genişletilmelidir.
- **Katalog:** `Exercise` değer tipidir; `name/steps/tips` seçili dile göre `ExerciseTranslations.english`'ten gelir, yoksa Türkçe temel metin. Test, her hareketin İngilizce çevirisinin ve aynı adım/ipucu sayısının olduğunu doğrular.
- **Kalıcı metinler:** Program ve gün başlıkları DB'de dil bağımsız `templateKey` (`DayTemplateKind`) olarak tutulur, ekranda seçili dile çevrilir. Eski kayıtlar için `title/focus` yedek olarak durur. `WorkoutSession.templateKey` ve `ProgramDay.templateKey` yeni sütunlardır, varsayılan değerleri `""` (SwiftData hafif migrasyon ile uyumlu).
- **Simülasyonlar:** Pozlar **`tools/gen_simulations.py`** içinde tanımlıdır; `Core/Simulation/SimulationData.generated.swift` bu betikle üretilir. Elle düzenleme; betiği değiştirip `python tools/gen_simulations.py` çalıştır. `--preview out.png` tüm pozları tek görsele çizer (Pillow gerekir). Hangi hareketin hangi animasyonu kullandığı `Exercise.simulationKind` içindedir (`Core/Simulation/SimulationKind.swift`); bazı makine/kablo hareketleri en yakın serbest ağırlık animasyonunu kullanır.
- **Antrenman akışı:** `AppRouter.activeSession` ile tam ekran açılır; oturum başlar başlamaz diske yazılır. Ekran görüntüsü/antrenman bitirme mantığı `ActiveWorkoutViewModel`'dedir. Önceki antrenman performansı ön-doldurulur; tüm setler üst tekrar sınırına çıktıysa "ağırlığı artır" önerisi çıkar (double progression).
- **Analizler:** `ProgressAnalytics` ve `ProgressionSimulator` SwiftData'dan bağımsız saf kodlardır; testleri `HomeSportsTests/FeatureTests.swift`.
- **Hamilelik modu:** Program oluşturucunun ilk sorusu program türüdür (`ProgramMode`: `standard` / `prenatal`). Hamilelikte hafta (tamamlanmış), konum, ekipman (`Equipment.prenatalHomeSelectable`: pilates topu, lastik, dambıl, ayarlanabilir sehpa), spor geçmişi ve gün sayısı (2–5) sorulur; "doktorum onay verdi" işaretlenmeden program oluşturulamaz.
  - Hareketler ayrı katalogdadır (`PrenatalCatalog`, 42 hareket, `pn_` önekli, TR+EN yan yana). Her hareketin `trimesters` kümesi vardır; boş küme = genel hareket. Genel üretici hamilelik hareketlerini, hamilelik üreticisi genel hareketleri asla seçmez.
  - Kurallar: ilk trimesterden sonra sırtüstü hareket yok, yüzüstü/crunch/plank/zıplama yok, dengeli ve yüklü hareketler 3. trimesterde çıkar, 3. trimesterde ve yeni başlayanlarda set sayısı düşer. Günler Güç A → Güç B → Hareketlilik diye döner; her gün pelvik taban ile biter. "Ağırlığı artır" önerisi hamilelik hareketlerinde kapalıdır.
  - Profilde tahmini doğum tarihi saklanır (`UserProfile.dueDate`); hafta `PregnancyCalendar` ile her gün yeniden hesaplanır. Program `WorkoutProgram.trimesterRaw` ile üretildiği trimesteri bilir; trimester değişince ana sayfadaki kart "programı güncelle" der.
  - Yeni kalıplar (`mobility`, `pelvicFloor`, `breathing`) ve çoğu hamilelik hareketi için animasyon yoktur (`Exercise.showsSimulation == false` → simülasyon kartı gizlenir).
  - Yeni SwiftData sütunlarının hepsi varsayılan değerlidir (hafif migrasyon). Tıbbi içerik genel rehber niteliğindedir; metinleri değiştirirken temkinli tarafta kal.
- **Kişiler:** `UserProfile` bir kişidir (`uuid`, `displayName`, `colorIndex`). `WorkoutProgram.ownerID` ve `WorkoutSession.ownerID` kişiye bağlar; seçili kişi `PeopleStore` (`UserDefaults["activePersonID"]`). Her kişinin tek programı vardır; `ProgramRepository.replaceProgram(..., person:)` yalnızca o kişinin programını değiştirir. Önceki ağırlık ön-doldurma ve yarım antrenman kişiye özeldir. Eski tek kişilik veriler açılışta `PeopleMigration` ile ilk kişiye ("Ben") bağlanır. Ekranlar `@Query` sonucunu `.owned(by: profiles.active)` ile süzer.
- **Videolar:** seçimler `tools/exercise_videos.json` içindedir (her hareket için `pick`: YouTube id, başlık, kanal, süre). Bir videoyu değiştirmek için `pick`'i düzenle, `python3 tools/gen_videos.py` çalıştır. Oynatıcı `WKWebView` + youtube-nocookie gömme; YouTube referer istediği için HTML `https://<bundle id>` tabanıyla yüklenir. İnternet gerekir. Test: her katalog hareketinin videosu olmalı.
- **Yeni başlayan odağı:** varsayılan seviye "yeni başlıyorum". `ExerciseCatalog.advancedIDs` (halter squat/bench, barfiks, Bulgarian split squat vb.) yeni başlayanlara ancak aynı kalıpta başka seçenek yoksa önerilir. Vücut ağırlığı hareketlerinde antrenman ekranında KG satırı gizlenir.
- **Buton tasarımı:** `Core/DesignSystem/Theme.swift` — `PrimaryButtonStyle(kind: .accent/.success/.neutral)`, `SecondaryButtonStyle`, `PillButtonStyle`, `PressableStyle`, `ChipPicker`, `.card()`, `.heroCard()`.

## 7. Test

```bash
xcodebuild test -project HomeSports.xcodeproj -scheme HomeSports \
  -destination 'platform=iOS Simulator,name=iPhone 16 Pro Max' CODE_SIGNING_ALLOWED=NO
```
47 birim testi (program üretici, çeviri, simülasyon verisi, analizler, ilerleme simülatörü, hamilelik, gebelik takvimi, videolar, yeni başlayan kuralı, kişilere göre veri ayrımı). Mac'te yerel: **TEST SUCCEEDED** (47/47).
UI akışları (`testCaptureMainFlow`, `testCapturePrenatalFlow`) temiz kurulum ister; her birini uygulamayı simülatörden silip `-only-testing:HomeSportsUITests/ScreenshotTests/<test>` ile ayrı çalıştır.

UI akışı + ekran görüntüleri: şema **Screenshots** (`ScreenshotTests`), çıktı `/tmp/HomeSportsShots/*.png`.
CI karşılığı: `gh workflow run Screenshots --ref main`. (Mac'te cihaz adı farklıysa `-destination`'ı uyarla.)

## 8. Durum ve bilinen eksikler

Doğrulananlar (CI ve simülatör ekran görüntüleriyle): derleme, 27 test, onboarding → program → antrenman → ilerleme → dil değişimi akışı, TR ve EN ekranlar, açık mod.

**Doğrulanmadı / yapılacaklar:**
- Mac'te (Xcode 27.2, iPhone 18 Pro Max simülatörü) 47 birim testi ve iki UI akışı geçti; iPhone 13'e kurulup açıldı. iPhone 16 Pro Max'e henüz kurulmadı.
- Hamilelik hareketlerinin çoğunda animasyon yok; pilates topu için çöp adam pozu eklenebilir (`tools/gen_simulations.py`).
- **Gerçek cihazda hiç çalıştırılmadı** (haptik, ekran kapanmaması, performans).
- **Karanlık mod** gözle kontrol edilmedi.
- Onboarding'de kaydırılan içeriğin saat satırının altından görünmesi düzeltildi (`.toolbarBackground(.visible…)`); düzeltmeden sonra yeniden ekran görüntüsü alınmadı.
- Simülasyonlar temsilidir; video yerine geçmez. Egzersiz videoları yalnızca YouTube arama bağlantısıdır (uydurma video ID'si kullanılmadı).
- Hareket sayısı 59 (rakip uygulama 500+ iddia ediyor). Eklemek için `ExerciseCatalog.swift` + `ExerciseCatalogEN.swift` + gerekirse simülasyon eşlemesi.
- Bundle ID `com.mehmetarslan.homesports`, Team `88747P2XYA` (ücretsiz Personal Team) `project.yml`'de; imza 7 günde bir yenilenmeli (bölüm 4.4).
- Uygulamanın görünen adı **Formda** (`INFOPLIST_KEY_CFBundleDisplayName`); kod, hedef ve bundle ID adı `HomeSports` olarak kaldı (değiştirmek telefondaki verileri siler).
- İkon: `HomeSports/Resources/Assets.xcassets/AppIcon.appiconset`, `swift tools/make_icon.swift <çıktı.png>` ile üretilir. Koyu/renkli (tinted) ikon varyantları yok.
- Dinlenme sayacı bitince bildirim yok; yalnızca uygulama açıkken haptik var.
- Kişi başına tek program tutulur; programı değiştirmek o kişinin eski programını siler (geçmiş antrenmanlar etkilenmez).
- Videolar otomatik seçildi (başlık ve kanal eşleşmesiyle); içerikleri tek tek izlenip doğrulanmadı. Hamilelik videoları özellikle gözden geçirilmeli.

## 9. Fikirler (öncelik sırasız)

Dinlenme bitişi için yerel bildirim · Apple Health'e antrenman yazma · Live Activity / Dynamic Island'da dinlenme sayacı · kendi hareketini ekleme · set notları ve RPE · veri dışa aktarma (CSV) · daha fazla hareket ve gömülü video.

## 10. Mac'teki Claude Code için kısa talimat

> Bu repo bir SwiftUI/SwiftData iOS uygulaması. `brew install xcodegen && xcodegen generate` ile projeyi üret.
> `project.yml`'e kullanıcının Team ID'sini ve benzersiz bundle ID'sini ekle, tekrar üret.
> Önce simülatörde `xcodebuild test` ile testlerin geçtiğini doğrula, sonra bağlı iPhone'lara bölüm 4.3'teki komutlarla kur.
> `SimulationData.generated.swift` dosyasını elle düzenleme. Kullanıcı Türkçe konuşur; yanıtları Türkçe ver.
