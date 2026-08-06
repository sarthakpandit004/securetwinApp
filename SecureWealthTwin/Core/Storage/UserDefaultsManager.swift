import Foundation

// MARK: - UserDefaults wrapper (replaces localStorage)

final class UserDefaultsManager {
    static let shared = UserDefaultsManager()
    private let defaults = UserDefaults.standard
    private init() {}

    // Auth
    var userJSON: String? {
        get { defaults.string(forKey: "swt_user") }
        set { defaults.set(newValue, forKey: "swt_user") }
    }

    var storedUser: UserData? {
        get {
            guard let json = userJSON, let data = json.data(using: .utf8) else { return nil }
            return try? JSONDecoder().decode(UserData.self, from: data)
        }
        set {
            guard let user = newValue, let data = try? JSONEncoder().encode(user),
                  let str = String(data: data, encoding: .utf8) else {
                userJSON = nil; return
            }
            userJSON = str
        }
    }

    func clearUser() {
        defaults.removeObject(forKey: "swt_user")
        defaults.removeObject(forKey: "swt_registered_uuid")
    }

    // Preferences
    var darkMode: Bool {
        get { defaults.bool(forKey: "dark_mode") }
        set { defaults.set(newValue, forKey: "dark_mode") }
    }

    var preferredLanguage: String {
        get { defaults.string(forKey: "preferred_language") ?? "en" }
        set { defaults.set(newValue, forKey: "preferred_language") }
    }

    var consentAccepted: Bool {
        get { defaults.bool(forKey: "swt_consent_accepted") }
        set { defaults.set(newValue, forKey: "swt_consent_accepted") }
    }

    var voiceReplyEnabled: Bool {
        get { defaults.object(forKey: "swt_voice_reply") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "swt_voice_reply") }
    }

    // Session data (replaces localStorage for assets/liabilities/goals)
    var sessionAssets: [[String: Any]] {
        get { defaults.object(forKey: "swt_assets") as? [[String: Any]] ?? [] }
        set { defaults.set(newValue, forKey: "swt_assets") }
    }

    var sessionLiabilities: [[String: Any]] {
        get { defaults.object(forKey: "swt_liabilities") as? [[String: Any]] ?? [] }
        set { defaults.set(newValue, forKey: "swt_liabilities") }
    }

    var sessionGoals: [[String: Any]] {
        get { defaults.object(forKey: "swt_goals") as? [[String: Any]] ?? [] }
        set { defaults.set(newValue, forKey: "swt_goals") }
    }

    // Sleep on it
    var sleepOnItPending: [String: Any]? {
        get { defaults.dictionary(forKey: "sleep_on_it_pending") }
        set { defaults.set(newValue, forKey: "sleep_on_it_pending") }
    }

    // Last loss view
    var lastLossViewTimestamp: Date? {
        get {
            let ms = defaults.double(forKey: "last_loss_view_timestamp")
            return ms > 0 ? Date(timeIntervalSince1970: ms / 1000) : nil
        }
        set { defaults.set((newValue?.timeIntervalSince1970 ?? 0) * 1000, forKey: "last_loss_view_timestamp") }
    }

    // Night lock
    var nightLockEnabled: Bool {
        get { defaults.bool(forKey: "night_lock_enabled") }
        set { defaults.set(newValue, forKey: "night_lock_enabled") }
    }
    var nightLockStart: String {
        get { defaults.string(forKey: "night_lock_start") ?? "22:00" }
        set { defaults.set(newValue, forKey: "night_lock_start") }
    }
    var nightLockEnd: String {
        get { defaults.string(forKey: "night_lock_end") ?? "07:00" }
        set { defaults.set(newValue, forKey: "night_lock_end") }
    }

    // API base URL
  var apiBaseURL: String {
    // Custom override takes priority (set by user or tests)
    if let custom = defaults.string(forKey: "api_base_url") { return custom }
    // Auto-detect: simulator uses localhost, physical iPhone uses Mac's WiFi IP
    #if targetEnvironment(simulator)
    return "http://localhost:8000/api/v1"
    #else
    return "http://192.168.1.39:8000/api/v1"   // Mac's WiFi IP — update if network changes
    #endif
  }

  // UUID for newly registered users — used directly as API userId
  var registeredUserUUID: String? {
    get { defaults.string(forKey: "swt_registered_uuid") }
    set { defaults.set(newValue, forKey: "swt_registered_uuid") }
  }
}
