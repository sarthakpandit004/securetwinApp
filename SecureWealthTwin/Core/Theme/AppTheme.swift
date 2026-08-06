import SwiftUI

// MARK: - App State (mirrors React App.js top-level state)

enum AuthStep {
    case login, otp, register1, register2, register3, app
}

@MainActor
final class AppState: ObservableObject {
    @Published var authStep: AuthStep = .login
    @Published var personaKey: String = "priya"
    @Published var activeFraudScenario: FraudScenario? = nil
    @Published var darkMode: Bool = UserDefaultsManager.shared.darkMode
    @Published var language: String = UserDefaultsManager.shared.preferredLanguage
    @Published var consentGiven: Bool = UserDefaultsManager.shared.consentAccepted
    @Published var showAmberBanner: Bool = false
    @Published var toastError: String? = nil
    @Published var toastSuccess: String? = nil
    @Published var disclaimerText: String = "Simulation Only — Not real financial advice"

    var currentPersona: Persona { Personas.all[personaKey] ?? Personas.all["priya"]! }

    func switchPersona(_ key: String) {
        // Switching to a demo persona clears the registered UUID so we use legacy IDs
        UserDefaultsManager.shared.registeredUserUUID = nil
        personaKey = key
    }

    /// Legacy integer userId for demo personas
    var currentLegacyUserId: Int {
        switch personaKey {
        case "arjun":  return 1
        case "priya":  return 2
        case "ramesh": return 3
        case "neha":   return 4
        default:       return UserDefaultsManager.shared.storedUser?.userId ?? 2
        }
    }

    /// The API user ID to use for all requests.
    /// Returns the real UUID for newly registered users, or the legacy int for demo personas.
    var currentUserAPIId: String {
        if let uuid = UserDefaultsManager.shared.registeredUserUUID { return uuid }
        return "\(currentLegacyUserId)"
    }

    func logout() {
        KeychainManager.shared.deleteToken()
        UserDefaultsManager.shared.clearUser()   // also clears registeredUserUUID
        authStep = .login
        personaKey = "priya"
    }

    func toggleDark() {
        darkMode.toggle()
        UserDefaultsManager.shared.darkMode = darkMode
    }

    func setLanguage(_ code: String) {
        language = code
        UserDefaultsManager.shared.preferredLanguage = code
    }
}

// MARK: - Color Palette (matches helpers.js C object + Dashboard.css variables)

enum AppColors {
    // Backgrounds
    static let bg         = Color("AppBackground")
    static let surface    = Color("Surface")
    static let surfaceAlt = Color("SurfaceAlt")

    // Borders
    static let border     = Color("Border")
    static let borderDark = Color("BorderDark")

    // Text
    static let text       = Color("TextPrimary")
    static let textSub    = Color("TextSecondary")
    static let textMuted  = Color("TextMuted")
    static let textFaint  = Color("TextFaint")

    // Semantic
    static let green       = Color("Green")
    static let greenLight  = Color("GreenLight")
    static let greenBorder = Color("GreenBorder")
    static let amber       = Color("Amber")
    static let amberLight  = Color("AmberLight")
    static let amberBorder = Color("AmberBorder")
    static let red         = Color("Red")
    static let redLight    = Color("RedLight")
    static let redBorder   = Color("RedBorder")

    // Brand
    static let primaryTeal = Color("PrimaryTeal")      // #005f52
    static let accentTeal  = Color("AccentTeal")       // #14b8a6
    static let ink         = Color("Ink")              // #1c1c1c
}

// MARK: - Corner Radius

enum AppRadius {
    static let small:  CGFloat = 8
    static let medium: CGFloat = 10
    static let large:  CGFloat = 14
    static let xl:     CGFloat = 16
    static let round:  CGFloat = 999
}

// MARK: - Typography

enum AppFont {
    static func caption(_ size: CGFloat = 11) -> Font { .system(size: size) }
    static func body(_ size: CGFloat = 13)   -> Font { .system(size: size) }
    static func label(_ size: CGFloat = 12)  -> Font { .system(size: size, weight: .medium) }
    static func headline(_ size: CGFloat = 16) -> Font { .system(size: size, weight: .semibold) }
    static func title(_ size: CGFloat = 20) -> Font { .system(size: size, weight: .bold) }
    static func mono(_ size: CGFloat = 12)  -> Font { .system(size: size, design: .monospaced) }
}

// MARK: - Shadow

struct CardShadow: ViewModifier {
    func body(content: Content) -> some View {
        content
            .shadow(color: .black.opacity(0.06), radius: 2, x: 0, y: 1)
    }
}

extension View {
    func cardShadow() -> some View { modifier(CardShadow()) }
}
