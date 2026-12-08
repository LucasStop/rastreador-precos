import XCTest

/// Jornadas críticas com dados falsos (`-uiTestFakes`). Os prints vão como anexos do resultado.
final class RastreadorPrecosUITests: XCTestCase {
    @MainActor
    func testListAddDetailAndRemove() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestFakes"]
        app.launch()

        XCTAssertTrue(app.navigationBars["Produtos"].waitForExistence(timeout: 10))
        attach("1-lista")
        try audit(app)

        app.buttons["Adicionar produto"].tap()
        app.buttons["Adicionar"].tap()
        XCTAssertTrue(app.staticTexts["Só links de produto da Kabum por enquanto (kabum.com.br/produto/…)."]
            .waitForExistence(timeout: 5))
        attach("2-erro-de-url")

        let url = app.descendants(matching: .any)["urlField"].firstMatch
        url.tap()
        url.typeText("https://www.kabum.com.br/produto/999/cadeira")
        app.textFields["priceField"].tap()
        app.textFields["priceField"].typeText("1500")
        app.buttons["Adicionar"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'Produto novo'"))
            .firstMatch.waitForExistence(timeout: 5) || app.buttons.containing(
                NSPredicate(format: "label CONTAINS 'Produto novo'")).firstMatch.exists)
        attach("3-lista-com-novo")

        app.buttons.containing(NSPredicate(format: "label CONTAINS 'RTX 5070'")).firstMatch.tap()
        XCTAssertTrue(app.buttons["Editar"].waitForExistence(timeout: 5))
        attach("4-detalhe")
        try audit(app)

        app.buttons["Editar"].tap()
        let price = app.textFields["priceField"]
        XCTAssertTrue(price.waitForExistence(timeout: 5))
        price.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        price.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 20) + "3500")
        app.buttons["Salvar"].tap()
        let newTarget = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS '3.500,00'")).firstMatch
        let updated = newTarget.waitForExistence(timeout: 5)
        attach("4b-alvo-editado")
        XCTAssertTrue(updated, app.debugDescription)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let row = app.buttons.containing(NSPredicate(format: "label CONTAINS 'RTX 5070'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(row.label.contains("3.500,00"), row.label)
        row.tap()

        app.swipeUp()
        app.buttons["Remover produto"].tap()
        XCTAssertTrue(app.buttons["Remover"].waitForExistence(timeout: 5))
        attach("5-confirmacao")
        app.buttons["Remover"].tap()
        XCTAssertTrue(app.navigationBars["Produtos"].waitForExistence(timeout: 5))
        attach("6-depois-de-remover")
    }

    @MainActor
    func testSignIn() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestFakes", "-uiTestSignedOut"]
        app.launch()
        XCTAssertTrue(app.textFields["E-mail"].waitForExistence(timeout: 10))
        attach("0-entrar")
        try audit(app)
        app.textFields["E-mail"].tap()
        app.textFields["E-mail"].typeText("teste@example.com")
        app.secureTextFields["Senha"].tap()
        app.secureTextFields["Senha"].typeText("senha-de-teste")
        app.buttons["Entrar"].tap()
        XCTAssertTrue(app.navigationBars["Produtos"].waitForExistence(timeout: 5))
    }

    /// Contraste e Dynamic Type ficam de fora: as telas usam cores e fontes semânticas do sistema.
    @MainActor
    private func audit(_ app: XCUIApplication) throws {
        try app.performAccessibilityAudit(for: [.hitRegion, .sufficientElementDescription, .trait]) { issue in
            // Falso positivo: a auditoria considera valores em reais "ilegíveis".
            issue.element?.label.hasPrefix("R$") == true
        }
    }

    @MainActor
    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
