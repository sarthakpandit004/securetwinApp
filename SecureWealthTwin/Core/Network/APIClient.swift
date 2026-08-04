import Foundation

// MARK: - API Client

// All paths are relative to baseURL which already includes /api/v1
// baseURL = http://localhost:8000/api/v1
// so path "/health/all" → http://localhost:8000/api/v1/health/all ✓

@MainActor
final class APIClient {
    static let shared = APIClient()
    private init() {}

    private var baseURL: URL {
        let stored = UserDefaults.standard.string(forKey: "api_base_url") ?? "http://localhost:8000/api/v1"
        return URL(string: stored)!
    }

    // MARK: - Request builder

    private func makeRequest(
        path: String,
        method: String = "GET",
        body: [String: Any]? = nil,
        requiresAuth: Bool = true
    ) -> URLRequest {
        // appendingPathComponent double-slashes; use direct string concat instead
        let urlString = baseURL.absoluteString.hasSuffix("/")
            ? baseURL.absoluteString + path.dropFirst()
            : baseURL.absoluteString + path
        var request = URLRequest(url: URL(string: urlString)!, timeoutInterval: 15)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(UserDefaultsManager.shared.preferredLanguage, forHTTPHeaderField: "Accept-Language")
        if requiresAuth, let token = KeychainManager.shared.token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let body {
            request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        }
        return request
    }

    private func perform<T: Decodable>(_ request: URLRequest) async throws -> T {
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw APIError.noResponse }
        if http.statusCode == 401 { throw APIError.unauthorized }
        guard (200..<300).contains(http.statusCode) else {
            let msg = (try? JSONDecoder().decode([String: String].self, from: data))?["error"] ?? "Request failed (\(http.statusCode))"
            throw APIError.serverError(http.statusCode, msg)
        }
        let decoder = JSONDecoder()
        // Unwrap NestJS envelope { success, data, timestamp }
        if let envelope = try? decoder.decode(BackendEnvelopeDecoder<T>.self, from: data) {
            return envelope.data
        }
        return try decoder.decode(T.self, from: data)
    }

    private func performRaw(_ request: URLRequest) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw APIError.noResponse }
        if http.statusCode == 401 { throw APIError.unauthorized }
        guard (200..<300).contains(http.statusCode) else {
            throw APIError.serverError(http.statusCode, "HTTP \(http.statusCode)")
        }
        return data
    }

    // MARK: - Health

    func checkHealth() async throws -> Bool {
        let req = makeRequest(path: "/health/all", requiresAuth: false)
        _ = try await performRaw(req)
        return true
    }

    // MARK: - Auth

    func register(name: String, email: String, phone: String?, password: String,
                  panNumber: String?, occupation: String?, annualIncome: Double?, riskProfile: String) async throws -> RegisterResponse {
        var body: [String: Any] = ["name": name, "email": email, "password": password]
        if let phone     { body["phone"]        = phone }
        if let pan       = panNumber { body["panNumber"]   = pan }
        if let occ       = occupation { body["occupation"]  = occ }
        if let income    = annualIncome { body["annualIncome"] = income }
        body["riskProfile"] = riskProfile
        let req = makeRequest(path: "/auth/register", method: "POST", body: body, requiresAuth: false)
        return try await perform(req)
    }

    func login(userId: Int, password: String, deviceId: String, username: String? = nil) async throws -> LoginResponse {
        var body: [String: Any] = ["password": password, "deviceId": deviceId]
        if let uname = username, !uname.isEmpty, Int(uname) == nil {
            body["username"] = uname
        } else {
            body["userId"] = userId
        }
        let req = makeRequest(path: "/auth/login/legacy", method: "POST", body: body, requiresAuth: false)
        return try await perform(req)
    }

    func loadProfile() async throws -> ProfileResponse {
        return try await perform(makeRequest(path: "/auth/profile"))
    }

    func saveNightLock(enabled: Bool, start: String, end: String) async throws {
        _ = try await performRaw(makeRequest(
            path: "/auth/settings/night-lock", method: "POST",
            body: ["enabled": enabled, "start": start, "end": end]
        ))
    }

    func saveNominee(_ nominee: NomineeInput) async throws {
        _ = try await performRaw(makeRequest(
            path: "/auth/settings/nominee", method: "POST",
            body: ["name": nominee.name, "phone": nominee.phone,
                   "relation": nominee.relation, "isEmergencyHeir": nominee.isEmergencyHeir]
        ))
    }

    // MARK: - Dashboard

    func fetchDashboard(userId: Int) async throws -> DashboardResponse {
        return try await perform(makeRequest(path: "/user/\(userId)/dashboard"))
    }

    // UUID-aware version — used for newly registered users
    func fetchDashboardByStringId(userId: String) async throws -> DashboardResponse {
        return try await perform(makeRequest(path: "/user/\(userId)/dashboard"))
    }

    func fetchGoals(userId: Int) async throws -> [GoalItem] {
        return try await perform(makeRequest(path: "/user/\(userId)/goals"))
    }

    func addGoal(userId: Int, title: String, targetAmount: Double, deadline: String) async throws -> GoalItem {
        // requiresAuth: true — sends JWT if present, graceful if expired
        let req = makeRequest(
            path: "/user/\(userId)/goals", method: "POST",
            body: ["title": title, "targetAmount": targetAmount, "deadline": deadline],
            requiresAuth: true
        )
        return try await perform(req)
    }

    // MARK: - News

    func fetchNews() async throws -> NewsResponse {
        return try await perform(makeRequest(path: "/news", requiresAuth: false))
    }

    // MARK: - Compliance

    func fetchCompliance() async throws -> ComplianceResponse {
        return try await perform(makeRequest(path: "/chat/compliance", requiresAuth: false))
    }

    // MARK: - Assets

    func fetchAssets(userId: Int) async throws -> [AssetItem] {
        return try await perform(makeRequest(path: "/user/\(userId)/assets"))
    }

    func addAsset(userId: Int, label: String, value: Double) async throws -> AssetItem {
        return try await perform(makeRequest(
            path: "/user/\(userId)/assets", method: "POST",
            body: ["label": label, "value": value]
        ))
    }

    // MARK: - Fraud / Actions (public — no JWT needed)

    func executeAction(_ payload: [String: Any]) async throws -> FraudActionResponse {
        return try await perform(makeRequest(path: "/action/execute", method: "POST", body: payload, requiresAuth: false))
    }

    func fetchRiskHistory() async throws -> RiskHistoryResponse {
        return try await perform(makeRequest(path: "/risk/history/all", requiresAuth: false))
    }

    // MARK: - Chat

    func sendChatMessage(userId: String, message: String, history: [[String: String]], language: String, profile: [String: Any]) async throws -> ChatResponse {
        return try await perform(makeRequest(
            path: "/chat/message", method: "POST",
            body: ["userId": userId, "message": message, "history": history,
                   "language": language, "profile": profile],
            requiresAuth: false
        ))
    }

    // MARK: - Portfolio

    func fetchPortfolioHistory(userId: Int) async throws -> PortfolioHistoryResponse {
        return try await perform(makeRequest(path: "/portfolio/\(userId)/history"))
    }

    // MARK: - Net Worth / Aggregator

    func fetchNetWorthProfile(userId: Int) async throws -> NetWorthProfileResponse {
        return try await perform(makeRequest(path: "/user/\(userId)/profile"))
    }

    func fetchAggregator(userId: Int) async throws -> AggregatorResponse {
        return try await perform(makeRequest(path: "/user/\(userId)/aggregator"))
    }

    // MARK: - Goals Projection

    func fetchGoalProjection(currentSavings: Double, monthlyContribution: Double, goalAmount: Double, expectedReturn: Double, monthsRemaining: Int) async throws -> GoalProjectionResponse {
        return try await perform(makeRequest(
            path: "/recommend/goal-projection", method: "POST",
            body: ["current_savings": currentSavings, "monthly_contribution": monthlyContribution,
                   "goal_amount": goalAmount, "expected_return_pct": expectedReturn,
                   "months_remaining": monthsRemaining]
        ))
    }
}

// MARK: - Errors

enum APIError: LocalizedError {
    case noResponse
    case unauthorized
    case serverError(Int, String)
    case decodingFailed(Error)

    var errorDescription: String? {
        switch self {
        case .noResponse: return "No response from server"
        case .unauthorized: return "Session expired. Please log in again."
        case .serverError(let code, let msg): return "Server error \(code): \(msg)"
        case .decodingFailed(let e): return "Failed to parse response: \(e.localizedDescription)"
        }
    }
}
