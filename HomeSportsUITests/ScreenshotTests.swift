import XCTest

/// Uygulamayı baştan sona gezip ekran görüntülerini host makinede /tmp/HomeSportsShots altına yazar.
/// Her test temiz kurulum ister; tek tek çalıştır:
/// `-only-testing:HomeSportsUITests/ScreenshotTests/<test adı>` (öncesinde uygulamayı simülatörden sil).
final class ScreenshotTests: XCTestCase {
    private let outputDirectory = URL(fileURLWithPath: "/tmp/HomeSportsShots", isDirectory: true)
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = true
        try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
        XCUIDevice.shared.appearance = .light
        app = XCUIApplication()
        // Simülatörün dili ne olursa olsun akış Türkçe başlar; sonda uygulama içinden İngilizceye geçilir.
        app.launchArguments += ["-appLanguage", "tr"]
        app.launch()
    }

    func testCaptureMainFlow() {
        // 1) Adım adım program oluşturucu
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 20))
        enterName("Mehmet")
        shot("01-isim")
        tapContinue()                                    // isim
        shot("02-program-turu")
        tapContinue()                                    // genel antrenman (varsayılan)
        tapContinue()                                    // evde (varsayılan)
        for name in ["Dambıl", "Ayarlanabilir", "Barfiks"] { button(name).tap() }
        shot("03-ekipman")
        tapContinue()
        shot("04-deneyim")
        tapContinue()                                    // yeni başlıyorum (varsayılan)
        shot("05-gun-sayisi")
        tapContinue()
        shot("06-ozet")
        button("PROGRAMI OLUŞTUR").tap()

        // 2) Ana sayfa
        XCTAssertTrue(app.tabBars.buttons["Ana Sayfa"].waitForExistence(timeout: 10))
        shot("07-ana-sayfa")

        // 3) Antrenman
        tapWhenVisible(button("ANTRENMANI BAŞLAT"))
        XCTAssertTrue(app.buttons["Bitir"].waitForExistence(timeout: 10))
        let plusWeight = app.buttons["KG artır"]
        if plusWeight.exists { for _ in 0..<5 { plusWeight.tap() } }
        shot("08-antrenman")
        button("TAMAM").tap()
        shot("09-dinlenme")

        // 4) Hareket detayı ve video
        button("Nasıl yapılır").tap()
        XCTAssertTrue(app.buttons["Kapat"].waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 4)                 // videonun yüklenmesini bekle
        shot("10-hareket-videosu")
        let player = app.webViews.firstMatch
        if player.exists {
            player.tap()
            Thread.sleep(forTimeInterval: 6)
            shot("10b-video-oynuyor")
        }
        app.buttons["Kapat"].tap()

        // 5) Diğer sekmeler
        leaveWorkoutForLater()
        XCTAssertTrue(app.tabBars.buttons["Program"].waitForExistence(timeout: 5))
        app.tabBars.buttons["Program"].tap()
        shot("11-program")
        app.tabBars.buttons["Kütüphane"].tap()
        shot("12-kutuphane")

        // 6) Antrenmanı bitir ki ilerleme ekranında gerçek veri olsun
        app.tabBars.buttons["Ana Sayfa"].tap()
        button("DEVAM ET").tap()
        XCTAssertTrue(app.buttons["Bitir"].waitForExistence(timeout: 10))
        button("TAMAM").tap()
        app.buttons["Bitir"].tap()
        XCTAssertTrue(app.buttons["Kaydet ve Bitir"].waitForExistence(timeout: 5))
        app.buttons["Kaydet ve Bitir"].tap()

        // 7) İlerleme
        XCTAssertTrue(app.tabBars.buttons["İlerleme"].waitForExistence(timeout: 10))
        app.tabBars.buttons["İlerleme"].tap()
        shot("13-ilerleme")

        // 8) Dil değişimi
        app.tabBars.buttons["Ana Sayfa"].tap()
        shot("14-ana-sayfa-tamamlandi")
        app.buttons["Ayarlar"].tap()
        XCTAssertTrue(button("English").waitForExistence(timeout: 5))
        button("English").tap()
        app.buttons["Close"].tap()
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 5))
        shot("15-home-english")
    }

    /// Hamilelik programı + ikinci kişi ekleme ve kişiler arasında geçiş.
    func testCapturePrenatalFlow() {
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 20))
        enterName("Ayşe")
        tapContinue()
        button("Hamilelik").tap()
        shot("p01-program-turu")
        tapContinue()

        let increment = app.buttons["Hafta artır"]
        for _ in 0..<12 { increment.tap() }              // 12 -> 24. hafta (2. trimester)
        shot("p02-hafta")
        tapContinue()
        tapContinue()                                    // evde
        button("Pilates Topu").tap()
        shot("p03-ekipman")
        tapContinue()
        tapContinue()                                    // deneyim
        tapContinue()                                    // gün sayısı

        let approval = app.switches.firstMatch
        XCTAssertTrue(approval.waitForExistence(timeout: 5))
        let knob = approval.switches.firstMatch          // iOS 26+: dokunulabilir anahtar iç içe ikinci eleman
        (knob.exists ? knob : approval).tap()
        XCTAssertEqual(approval.value as? String, "1", "doktor onayı açılmadı")
        shot("p04-guvenlik")
        tapContinue()
        shot("p05-ozet")
        button("PROGRAMI OLUŞTUR").tap()

        XCTAssertTrue(app.tabBars.buttons["Ana Sayfa"].waitForExistence(timeout: 10))
        shot("p06-ana-sayfa")

        tapWhenVisible(button("ANTRENMANI BAŞLAT"))
        XCTAssertTrue(app.buttons["Bitir"].waitForExistence(timeout: 10))
        shot("p07-antrenman")
        button("Çık").tap()
        XCTAssertTrue(button("Sonra devam et").waitForExistence(timeout: 5))
        shot("p08-cikis-menusu")
        button("Sonra devam et").tap()

        // İkinci kişi
        XCTAssertTrue(app.buttons["Kişi ekle"].waitForExistence(timeout: 10))
        app.buttons["Kişi ekle"].tap()
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 5))
        enterName("Mehmet")
        tapContinue()                                    // isim
        tapContinue()                                    // genel
        button("Spor Salonunda").tap()
        tapContinue()
        tapContinue()                                    // deneyim
        tapContinue()                                    // gün
        button("PROGRAMI OLUŞTUR").tap()
        XCTAssertTrue(button("ANTRENMANI BAŞLAT").waitForExistence(timeout: 10))
        shot("p09-ikinci-kisi")

        // Ayşe'ye geri dön: yarım antrenmanı yerinde olmalı.
        app.buttons["Ayşe"].tap()
        XCTAssertTrue(button("DEVAM ET").waitForExistence(timeout: 5))
        shot("p10-kisi-degisimi")
    }

    // MARK: Yardımcılar

    private func enterName(_ name: String) {
        let field = app.textFields.firstMatch
        field.tap()
        field.typeText(name)
    }

    private func tapContinue() {
        let next = button("DEVAM")
        XCTAssertTrue(next.waitForExistence(timeout: 5))
        next.tap()
        Thread.sleep(forTimeInterval: 0.5)               // sayfa geçişi
    }

    /// "Çık" menüsünden "Sonra devam et": oturum açık kalır.
    private func leaveWorkoutForLater() {
        button("Çık").tap()
        XCTAssertTrue(button("Sonra devam et").waitForExistence(timeout: 5))
        button("Sonra devam et").tap()
    }

    /// Öğe alttaki sekme çubuğunun ya da sabit butonun arkasında kalmasın diye görünür alana kaydırır.
    private func tapWhenVisible(_ element: XCUIElement, maxSwipes: Int = 8) {
        let visibleBottom = app.frame.height * 0.8
        var swipes = 0
        while swipes < maxSwipes, !(element.exists && element.isHittable && element.frame.maxY < visibleBottom) {
            app.swipeUp(velocity: .slow)
            swipes += 1
        }
        element.tap()
    }

    private func button(_ labelPart: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", labelPart)).firstMatch
    }

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 1.0)   // animasyonların bitmesini bekle
        let screenshot = XCUIScreen.main.screenshot()
        try? screenshot.pngRepresentation.write(to: outputDirectory.appendingPathComponent("\(name).png"))

        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
