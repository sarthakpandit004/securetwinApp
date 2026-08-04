import Foundation
import SwiftUI

// MARK: - Shared Registration ViewModel
// Holds all data across the 3 registration steps and calls the backend on submit

@MainActor
final class RegisterViewModel: ObservableObject {

    // ─── Step 1: Personal Info ────────────────────────────────────────────
    @Published var fullName   = ""
    @Published var email      = ""
    @Published var phone      = ""
    @Published var dob        = ""
    @Published var panNumber  = ""

    // ─── Step 2: Financial Profile ────────────────────────────────────────
    @Published var annualIncome = ""
    @Published var occupation   = ""
    @Published var riskIdx      = 1          // 0=Conservative 1=Balanced 2=Aggressive
    @Published var investmentGoal = ""

    // ─── Step 3: Credentials ─────────────────────────────────────────────
    @Published var username         = ""
    @Published var password         = ""
    @Published var confirmPassword  = ""
    @Published var agreedToTerms    = false

    // ─── UI State ─────────────────────────────────────────────────────────
    @Published var isLoading  = false
    @Published var errorMsg: String? = nil

    let riskOptions = ["Conservative", "Balanced", "Aggressive"]
    let riskProfiles = ["CONSERVATIVE", "BALANCED", "AGGRESSIVE"]

    weak var appState: AppState?

    func attach(_ state: AppState) { self.appState = state }

    // ─── Step 1 validation ────────────────────────────────────────────────
    func validateStep1() -> Bool {
        guard !fullName.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMsg = "Please enter your full name."; return false
        }
        guard email.contains("@") && email.contains(".") else {
            errorMsg = "Please enter a valid email address."; return false
        }
        errorMsg = nil
        return true
    }

    // ─── Step 2 validation ────────────────────────────────────────────────
    func validateStep2() -> Bool {
        guard !occupation.isEmpty else {
            errorMsg = "Please select your occupation."; return false
        }
        errorMsg = nil
        return true
    }

    // ─── Step 3 validation ────────────────────────────────────────────────
    func validateStep3() -> Bool {
        guard !username.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMsg = "Please choose a username."; return false
        }
        guard password.count >= 8 else {
            errorMsg = "Password must be at least 8 characters."; return false
        }
        guard password == confirmPassword else {
            errorMsg = "Passwords do not match."; return false
        }
        guard agreedToTerms else {
            errorMsg = "Please accept the terms and conditions."; return false
        }
        errorMsg = nil
        return true
    }

    // ─── Final submit → call backend ─────────────────────────────────────
    func register() async {
        guard validateStep3() else { return }
        isLoading = true
        errorMsg = nil

        let income = Double(annualIncome.replacingOccurrences(of: ",", with: ""))

        do {
            let res = try await APIClient.shared.register(
                name:         fullName,
                email:        email,
                phone:        phone.isEmpty ? nil : phone,
                password:     password,
                panNumber:    panNumber.isEmpty ? nil : panNumber,
                occupation:   occupation.isEmpty ? nil : occupation,
                annualIncome: income,
                riskProfile:  riskProfiles[riskIdx]
            )

            // Save JWT token
            KeychainManager.shared.token = res.accessToken

            // Store the real UUID so dashboard/API calls use the new user's data
            if let uuid = res.user.id {
                UserDefaultsManager.shared.registeredUserUUID = uuid
            }

            // Store minimal user info
            let userData = UserData(userId: 0, name: res.user.name ?? fullName)
            UserDefaultsManager.shared.storedUser = userData

            // Use balanced persona as display template; real data loads from backend
            let personaMap: [String: String] = ["AGGRESSIVE": "arjun", "CONSERVATIVE": "ramesh"]
            appState?.personaKey = personaMap[riskProfiles[riskIdx]] ?? "priya"
            appState?.authStep = .otp

        } catch APIError.serverError(let code, let msg) {
            if code == 409 {
                errorMsg = "This email is already registered. Please sign in instead."
            } else {
                errorMsg = msg
            }
        } catch {
            // Offline fallback — save locally and proceed
            let tempId = Int.random(in: 100...9999)
            let userData = UserData(userId: tempId, name: fullName)
            UserDefaultsManager.shared.storedUser = userData
            KeychainManager.shared.token = "demo-token-new-\(tempId)"
            appState?.personaKey = riskProfiles[riskIdx] == "AGGRESSIVE" ? "arjun" : "priya"
            appState?.authStep = .otp
        }

        isLoading = false
    }
}
