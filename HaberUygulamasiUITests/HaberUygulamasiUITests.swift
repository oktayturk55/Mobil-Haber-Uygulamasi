import XCTest

final class HaberUygulamasiUITests: XCTestCase {
    private let app = XCUIApplication()

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launch(_ country: String = "tr", dark: Bool = false) {
        app.launchArguments = ["-selectedCountry", country, "-isDarkMode", dark ? "YES" : "NO"]
        app.launch()
    }

    func testTabBarNavigation() {
        launch()
        app.tabBars.buttons["Arama"].tap()
        XCTAssertTrue(app.navigationBars["Arama"].waitForExistence(timeout: 4))
        app.tabBars.buttons["Kaydedilenler"].tap()
        XCTAssertTrue(app.navigationBars["Kaydedilenler"].waitForExistence(timeout: 4))
        app.tabBars.buttons["Ayarlar"].tap()
        XCTAssertTrue(app.navigationBars["Ayarlar"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.switches["bookmarkNotifications"].firstMatch.exists)
    }

    func testCategoryNavigation() {
        launch()
        let sports = app.buttons["category.sports"]
        XCTAssertTrue(sports.waitForExistence(timeout: 5))
        sports.tap()
        XCTAssertTrue(app.navigationBars["Spor"].waitForExistence(timeout: 4))
        app.navigationBars["Spor"].buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Haberler"].waitForExistence(timeout: 4))
    }

    func testLanguageAndTheme() {
        for (country, home, settings, dark) in [
            ("us", "News", "Settings", true),
            ("de", "Nachrichten", "Einstellungen", false),
            ("tr", "Haberler", "Ayarlar", true)
        ] {
            launch(country, dark: dark)
            XCTAssertTrue(app.navigationBars[home].waitForExistence(timeout: 5))
            app.tabBars.buttons[settings].tap()
            XCTAssertTrue(app.navigationBars[settings].waitForExistence(timeout: 4))
            let toggle = app.switches["darkMode"].firstMatch
            XCTAssertEqual(toggle.value as? String, dark ? "1" : "0")
            app.terminate()
        }
    }
}
