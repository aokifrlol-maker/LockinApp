import Foundation
import UIKit
import UserNotifications

enum PushupUnlockTier: Int, CaseIterable, Identifiable {
    case thirtyMinutes = 10
    case oneHour = 20
    case twoHours = 40

    var id: Int { rawValue }

    var pushupsRequired: Int { rawValue }

    var unlockMinutes: Int {
        switch self {
        case .thirtyMinutes: return 30
        case .oneHour: return 60
        case .twoHours: return 120
        }
    }

    var durationLabel: String {
        switch self {
        case .thirtyMinutes: return "30 min"
        case .oneHour: return "1 hour"
        case .twoHours: return "2 hours"
        }
    }

    var shortSummary: String {
        "\(pushupsRequired) push-ups → \(durationLabel)"
    }
}

@MainActor
final class AppGateEngine: ObservableObject {
    static let shared = AppGateEngine()

    @Published var pendingBlockedApp: String? = nil
    @Published var isGatePresented: Bool = false
    @Published var sharedUnlockExpiresAt: Date? = nil
    @Published var useSharedTimeBank: Bool = true {
        didSet { defaults.set(useSharedTimeBank, forKey: Keys.useSharedTimeBank) }
    }
    @Published var perAppExpirations: [String: Date] = [:]
    @Published var blockedAttemptsToday: Int = 0
    @Published var pushupsDoneToday: Int = 0
    @Published var shortcutsConfigured: Bool = false {
        didSet { defaults.set(shortcutsConfigured, forKey: Keys.shortcutsConfigured) }
    }

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let sharedExpires = "lockin.gate.sharedExpires"
        static let perAppExpires = "lockin.gate.perAppExpires"
        static let useSharedTimeBank = "lockin.gate.useSharedBank"
        static let blockedAttempts = "lockin.gate.blockedAttempts"
        static let pushupsToday = "lockin.gate.pushupsToday"
        static let lastResetDay = "lockin.gate.lastResetDay"
        static let shortcutsConfigured = "lockin.gate.shortcutsConfigured"
    }

    static let appURLSchemes: [String: String] = [
        "instagram": "instagram://app",
        "tiktok": "snssdk1233://",
        "snapchat": "snapchat://",
        "youtube": "youtube://",
        "reddit": "reddit://",
        "x": "twitter://",
        "twitter": "twitter://",
        "facebook": "fb://",
        "twitch": "twitch://",
        "discord": "discord://"
    ]

    init() {
        loadFromDisk()
    }

    func resetDailyCountersIfNeeded() {
        let todayKey = Self.dayKey(for: Date())
        if defaults.string(forKey: Keys.lastResetDay) != todayKey {
            blockedAttemptsToday = 0
            pushupsDoneToday = 0
            defaults.set(todayKey, forKey: Keys.lastResetDay)
            persistCounters()
        }
    }

    func remainingSeconds(for appName: String, now: Date = Date()) -> Int {
        if FocusTimerEngine.shared.isActive {
            return 0
        }
        let targetDate: Date?
        if useSharedTimeBank {
            targetDate = sharedUnlockExpiresAt
        } else {
            targetDate = perAppExpirations[appName.lowercased()]
        }
        guard let expiry = targetDate, expiry > now else { return 0 }
        return Int(ceil(expiry.timeIntervalSince(now)))
    }

    func isAppCurrentlyLocked(_ appName: String, now: Date = Date()) -> Bool {
        remainingSeconds(for: appName, now: now) <= 0
    }

    /// Called by `EnforceAppLockIntent` or `lockin://gate?app=...` the millisecond a guarded app is opened.
    @discardableResult
    func interceptAppLaunch(appName: String) -> Bool {
        resetDailyCountersIfNeeded()
        let cleanName = appName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Distracting App" : appName

        if isAppCurrentlyLocked(cleanName) {
            blockedAttemptsToday += 1
            persistCounters()
            pendingBlockedApp = cleanName
            isGatePresented = true
            LockinHaptics.warning()
            return true // Locked — keep LOCKIN in foreground on Push-Up Gate
        } else {
            // User has earned time left — seamlessly bounce back into the target app if it has a URL scheme
            pendingBlockedApp = nil
            isGatePresented = false
            openTargetAppIfPossible(cleanName)
            return false
        }
    }

    func grantUnlock(for appName: String, tier: PushupUnlockTier, completedPushups: Int, now: Date = Date()) {
        resetDailyCountersIfNeeded()
        let expiry = now.addingTimeInterval(TimeInterval(tier.unlockMinutes * 60))

        if useSharedTimeBank {
            sharedUnlockExpiresAt = expiry
            defaults.set(expiry.timeIntervalSince1970, forKey: Keys.sharedExpires)
        } else {
            perAppExpirations[appName.lowercased()] = expiry
            savePerAppExpirations()
        }

        pushupsDoneToday += completedPushups
        persistCounters()

        scheduleTimeExpiredAlert(appName: appName, fireDate: expiry)
        isGatePresented = false
        pendingBlockedApp = nil
        LockinHaptics.success()

        // Automatically open Instagram / TikTok / YouTube / etc. right after earning time!
        openTargetAppIfPossible(appName)
    }

    func revokeAllUnlocks() {
        sharedUnlockExpiresAt = nil
        perAppExpirations.removeAll()
        defaults.removeObject(forKey: Keys.sharedExpires)
        defaults.removeObject(forKey: Keys.perAppExpires)
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["lockin.gate.expired"])
    }

    func handleIncomingURL(_ url: URL) {
        guard url.scheme?.lowercased() == "lockin" else { return }
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        let appName = components?.queryItems?.first(where: { $0.name == "app" })?.value ?? "Social Media"
        _ = interceptAppLaunch(appName: appName)
    }

    func openTargetAppIfPossible(_ appName: String) {
        let key = appName.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        guard let scheme = Self.appURLSchemes[key], let url = URL(string: scheme) else { return }
        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        }
    }

    func openAppleShortcutsApp() {
        if let url = URL(string: "shortcuts://") {
            UIApplication.shared.open(url)
        }
    }

    private func scheduleTimeExpiredAlert(appName: String, fireDate: Date) {
        let interval = fireDate.timeIntervalSinceNow
        guard interval > 5 else { return }
        let content = UNMutableNotificationContent()
        content.title = "Time's Up — \(appName) Re-Locked"
        content.body = "Your earned screen time expired. Do 10 push-ups if you want another 30 minutes."
        content.sound = .defaultCritical

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let req = UNNotificationRequest(identifier: "lockin.gate.expired", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req)
    }

    private func persistCounters() {
        defaults.set(blockedAttemptsToday, forKey: Keys.blockedAttempts)
        defaults.set(pushupsDoneToday, forKey: Keys.pushupsToday)
    }

    private func savePerAppExpirations() {
        let raw = perAppExpirations.mapValues { $0.timeIntervalSince1970 }
        defaults.set(raw, forKey: Keys.perAppExpires)
    }

    private func loadFromDisk() {
        if defaults.object(forKey: Keys.useSharedTimeBank) != nil {
            useSharedTimeBank = defaults.bool(forKey: Keys.useSharedTimeBank)
        }
        shortcutsConfigured = defaults.bool(forKey: Keys.shortcutsConfigured)
        if let ts = defaults.object(forKey: Keys.sharedExpires) as? Double {
            let d = Date(timeIntervalSince1970: ts)
            if d > Date() { sharedUnlockExpiresAt = d }
        }
        if let dict = defaults.dictionary(forKey: Keys.perAppExpires) as? [String: Double] {
            var restored: [String: Date] = [:]
            let now = Date()
            for (k, ts) in dict {
                let d = Date(timeIntervalSince1970: ts)
                if d > now { restored[k] = d }
            }
            perAppExpirations = restored
        }
        blockedAttemptsToday = defaults.integer(forKey: Keys.blockedAttempts)
        pushupsDoneToday = defaults.integer(forKey: Keys.pushupsToday)
        resetDailyCountersIfNeeded()
    }

    private static func dayKey(for date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }
}
