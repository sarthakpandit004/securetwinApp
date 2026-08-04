import Foundation
import SwiftUI

// MARK: - Auth View Model (mirrors Login.js + App.js auth logic)

@MainActor
final class AuthViewModel: ObservableObject {
    @Published var username: String = ""
    @Published var password: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String? = nil

    // CAPTCHA
    @Published var captchaCode: String = ""
    @Published var captchaInput: String = ""
    @Published var captchaChars: [(String, Double)] = [] // (char, rotation)

    // OTP
    @Published var otpDigits: [String] = ["", "", "", "", "", ""]

    weak var appState: AppState?
    private var resolvedUsername: String = ""

    init() {
        generateCaptcha()
    }

    func attach(_ state: AppState) {
        self.appState = state
    }

    // MARK: - CAPTCHA (mirrors generateCaptcha() in Login.js)

    func generateCaptcha() {
        let chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        var code = ""
        var pairs: [(String, Double)] = []
        for _ in 0..<5 {
            let c = String(chars.randomElement()!)
            let rot = Double.random(in: -10...10)
            code.append(contentsOf: c)
            pairs.append((c, rot))
        }
        captchaCode = code
        captchaChars = pairs
        captchaInput = ""
    }

    // MARK: - Login (mirrors handleSubmit in Login.js)

    func login() async {
        guard !username.isEmpty, !password.isEmpty else {
            errorMessage = "Enter your username and passphrase"
            return
        }
        guard captchaInput.uppercased() == captchaCode else {
            errorMessage = "Invalid CAPTCHA"
            generateCaptcha()
            return
        }

        isLoading = true
        errorMessage = nil

        let demoUsers: [String: UserData] = [
            "priya":  UserData(userId: 2, name: "Priya Sharma"),
            "ramesh": UserData(userId: 3, name: "Ramesh Kumar"),
            "arjun":  UserData(userId: 1, name: "Arjun Mehta"),
            "neha":   UserData(userId: 4, name: "Neha Sharma"),
            "1":      UserData(userId: 1, name: "Arjun Mehta"),
            "2":      UserData(userId: 2, name: "Priya Sharma"),
            "3":      UserData(userId: 3, name: "Ramesh Kumar"),
            "4":      UserData(userId: 4, name: "Neha Sharma"),
        ]

    let cleanUsername = username.trimmingCharacters(in: .whitespaces).lowercased()
    let knownUser = demoUsers[cleanUsername]
    let resolvedId = knownUser?.userId ?? Int(cleanUsername)
    // Store the username for the API call so the backend can resolve it
    self.resolvedUsername = cleanUsername

        do {
            let res = try await APIClient.shared.login(
                userId: resolvedId ?? 1,
                password: password,
                deviceId: "ios-device",
                username: cleanUsername
            )
            KeychainManager.shared.token = res.token
            // Store a minimal UserData from the legacy response
            let userData = UserData(userId: res.user.userId, name: res.user.name)
            UserDefaultsManager.shared.storedUser = userData

            let personaMap: [Int: String] = [1: "arjun", 2: "priya", 3: "ramesh", 4: "priya"]
            appState?.personaKey = personaMap[res.user.userId] ?? "priya"
            appState?.authStep = .otp
        } catch APIError.serverError(_, let msg) {
            errorMessage = msg
            generateCaptcha()
        } catch {
            // Network failure — offline demo mode
            if let known = knownUser, password == "1234" {
                KeychainManager.shared.token = "demo-token-\(known.userId)"
                let userData = UserData(userId: known.userId, name: known.name)
                UserDefaultsManager.shared.storedUser = userData
                let personaMap: [Int: String] = [1: "arjun", 2: "priya", 3: "ramesh", 4: "priya"]
                appState?.personaKey = personaMap[known.userId] ?? "priya"
                appState?.authStep = .otp
            } else {
                errorMessage = "Can't reach the server — check your connection"
                generateCaptcha()
            }
        }
        isLoading = false
    }

    // MARK: - OTP Verify (mirrors OTP.js)

    func verifyOTP() {
        let code = otpDigits.joined()
        guard code.count == 6 else { return }
        // In demo/offline mode accept any 6-digit code
        // In production this would call the backend verification endpoint
        appState?.authStep = .app
    }

    func resendOTP() {
        // Mirror: would call backend to resend OTP
        otpDigits = Array(repeating: "", count: 6)
    }
}
