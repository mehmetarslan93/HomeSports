import XCTest

/// Uygulamayı baştan sona gezip ekran görüntülerini host makinede /tmp/HomeSportsShots altına yazar.
/// CI'daki "Screenshots" workflow'u bu klasörü artifact olarak yükler.
final class ScreenshotTests: XCTestCase {
    private let outputDirectory = URL(fileURLWithPath: "/tmp/HomeSportsShots", isDirectory: true)
    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = true
        try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
        XCUIDevice.shared.appearance = .dark
        app = XCUIApplication()
        // Simülatörün dili ne olursa olsun akış Türkçe başlar; sonda uygulama içinden İngilizceye geçilir.
        app.launchArguments += ["-appLanguage", "tr"]
        app.launch()
    }

    func testCaptureMainFlow() {
        // 1) Onboarding / program oluşturucu
        XCTAssertTrue(button("Evde").waitForExistence(timeout: 20))
        shot("01-onboarding")

        for name in ["Dambıl", "Ayarlanabilir", "Barfiks"] {
            button(name).tap()
        }
        shot("02-ekipman-secimi")

        app.swipeUp()
        shot("03-program-onizleme")

        button("PROGRAMI OLUŞTUR").tap()

        // 2) Dashboard
        XCTAssertTrue(app.tabBars.buttons["Ana Sayfa"].waitForExistence(timeout: 10))
        shot("04-dashboard")

        // 3) Antrenman takibi
        button("ANTRENMANI BAŞLAT").tap()
        XCTAssertTrue(app.buttons["Bitir"].waitForExistence(timeout: 10))
        let plusWeight = app.buttons["KG artır"]
        for _ in 0..<10 { plusWeight.tap() }
        shot("05-antrenman")

        button("TAMAM").tap()
        shot("06-antrenman-dinlenme")

        // 4) Hareket detayı
        button("Nasıl yapılır").tap()
        XCTAssertTrue(app.buttons["Kapat"].waitForExistence(timeout: 5))
        shot("07-hareket-detayi")
        app.buttons["Kapat"].tap()

        // 5) Diğer sekmeler
        app.buttons["Küçült"].tap()
        XCTAssertTrue(app.tabBars.buttons["Program"].waitForExistence(timeout: 5))
        shot("08-dashboard-devam-eden")

        app.tabBars.buttons["Program"].tap()
        shot("09-program")

        app.tabBars.buttons["Kütüphane"].tap()
        shot("10-kutuphane")

        // 6) Antrenmanı bitir ki ilerleme ekranında gerçek veri olsun
        app.tabBars.buttons["Ana Sayfa"].tap()
        button("DEVAM ET").tap()
        XCTAssertTrue(app.buttons["Bitir"].waitForExistence(timeout: 10))
        button("TAMAM").tap()
        button("TAMAM").tap()
        app.buttons["Bitir"].tap()
        XCTAssertTrue(app.buttons["Kaydet ve Bitir"].waitForExistence(timeout: 5))
        app.buttons["Kaydet ve Bitir"].tap()

        // 7) İlerleme ve simülatör
        XCTAssertTrue(app.tabBars.buttons["İlerleme"].waitForExistence(timeout: 10))
        app.tabBars.buttons["İlerleme"].tap()
        shot("11-ilerleme")
        app.swipeUp()
        shot("12-ilerleme-kas-dengesi")
        app.swipeDown()
        button("SİMÜLASYONU AÇ").tap()
        shot("13-ilerleme-simulatoru")
        app.swipeUp()
        shot("14-simulator-varsayimlar")

        // 8) Dil değişimi
        app.tabBars.buttons["Ana Sayfa"].tap()
        shot("15-dashboard-tamamlandi")
        app.buttons["Ayarlar"].tap()
        XCTAssertTrue(button("English").waitForExistence(timeout: 5))
        shot("16-ayarlar")
        button("English").tap()
        shot("17-settings-english")
        app.buttons["Close"].tap()
        XCTAssertTrue(app.tabBars.buttons["Home"].waitForExistence(timeout: 5))
        shot("18-dashboard-english")
        app.tabBars.buttons["Library"].tap()
        shot("19-library-english")
    }

    // MARK: Yardımcılar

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
