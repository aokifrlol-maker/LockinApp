import AppIntents
import Foundation

/// Primary Shortcuts Automation action:
/// Bind in Apple Shortcuts -> Automation -> App -> [Instagram, TikTok, Games...] Is Opened -> Run Immediately -> Enforce App Lock (LOCKIN).
struct EnforceAppLockIntent: AppIntent {
    static var title: LocalizedStringResource = "Enforce Push-Up App Lock"
    static var description = IntentDescription("Checks if you have earned screen time left. If expired or locked, immediately forces you into LOCKIN's Push-Up Gate.")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "App Name", default: "Social Media")
    var appName: String

    @MainActor
    func perform() async throws -> some IntentResult {
        _ = AppGateEngine.shared.interceptAppLaunch(appName: appName)
        return .result()
    }
}

/// Optional silent boolean check for advanced Shortcuts users who want a 2-step "If Locked -> Open LOCKIN" automation.
struct CheckIfAppLockedIntent: AppIntent {
    static var title: LocalizedStringResource = "Is App Locked?"
    static var description = IntentDescription("Returns true if the app requires push-ups to unlock right now.")
    static var openAppWhenRun: Bool = false

    @Parameter(title: "App Name", default: "Social Media")
    var appName: String

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Bool> {
        let locked = AppGateEngine.shared.isAppCurrentlyLocked(appName)
        return .result(value: locked)
    }
}

struct StartFocusIntent: AppIntent {
    static var title: LocalizedStringResource = "Start LOCKIN Focus Session"
    static var description = IntentDescription("Immediately start a committed focus session in LOCKIN.")
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Duration (Minutes)", default: 25)
    var durationMinutes: Int

    @Parameter(title: "Objective", default: "Deep Work")
    var objective: String

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        FocusTimerEngine.shared.startSession(
            objective: objective,
            mode: .deepWork,
            durationMinutes: durationMinutes,
            isStrictMode: true,
            modelContext: nil
        )
        return .result(dialog: "LOCKIN started a \(durationMinutes)-minute Strict Focus session.")
    }
}

struct LockinAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: EnforceAppLockIntent(),
            phrases: [
                "Enforce app lock in \(.applicationName)",
                "Check push-up lock in \(.applicationName)"
            ],
            shortTitle: "Enforce Push-Up Lock",
            systemImageName: "lock.shield.fill"
        )
        AppShortcut(
            intent: StartFocusIntent(),
            phrases: [
                "Start focus in \(.applicationName)",
                "Lock in with \(.applicationName)"
            ],
            shortTitle: "Start Focus",
            systemImageName: "scope"
        )
    }
}
