import XCTest

final class RastreadorPrecosUITests: XCTestCase {
    @MainActor
    func testAppLaunches() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.staticTexts["Rastreador de Precos"].waitForExistence(timeout: 5))
    }
}
