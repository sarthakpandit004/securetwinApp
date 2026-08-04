import XCTest
@testable import SecureWealthTwin

final class SecureWealthTwinTests: XCTestCase {

    // MARK: - Formatting Tests

    func testInrFormatting() {
        XCTAssertEqual(Double(1_00_00_000).inrFormatted, "₹1.0Cr")
        XCTAssertEqual(Double(5_00_000).inrFormatted, "₹5.0L")
        XCTAssertEqual(Double(45_000).inrFull, "₹45,000")
    }

    func testPersonaDataIntegrity() {
        let priya = Personas.all["priya"]
        XCTAssertNotNil(priya)
        XCTAssertEqual(priya?.name, "Priya S.")
        XCTAssertEqual(priya?.age, 27)
        XCTAssertTrue(priya?.goals.count ?? 0 > 0)
    }

    func testFraudScenariosCount() {
        XCTAssertEqual(FraudScenarios.all.count, 3)
        XCTAssertEqual(FraudScenarios.all.first { $0.level == .block }?.user, "Arjun")
    }

    func testLocalization() {
        XCTAssertEqual(t("en", "dashboard"), "Dashboard")
        XCTAssertEqual(t("hi", "dashboard"), "डैशबोर्ड")
        XCTAssertEqual(t("ta", "dashboard"), "டாஷ்போர்டு")
    }

    func testGoalProjectionCalculation() {
        let vm = GoalsViewModel()
        let base = vm.buildProjection(sip: 5000, annualReturn: 8)
        XCTAssertFalse(base.isEmpty)
        // Goal should be reached within 120 months
        let finalBalance = base.last?.balance ?? 0
        XCTAssertGreaterThanOrEqual(finalBalance, GoalsViewModel.goalAmount)
    }

    func testNetWorthCalculation() {
        let vm = NetWorthViewModel()
        let assets = vm.totalAssets
        let liabilities = vm.totalLiabilities
        XCTAssertEqual(vm.netWorth, assets - liabilities)
    }

    func testCaptchaGeneration() {
        let vm = AuthViewModel()
        XCTAssertEqual(vm.captchaCode.count, 5)
        XCTAssertEqual(vm.captchaChars.count, 5)
    }

    func testUserDefaultsManager() {
        let ud = UserDefaultsManager.shared
        ud.preferredLanguage = "hi"
        XCTAssertEqual(ud.preferredLanguage, "hi")
        ud.preferredLanguage = "en"
    }
}
