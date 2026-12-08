import AppIntents
import Foundation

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
            isStrictMode: false,
            modelContext: nil
        )
        return .result(dialog: "LOCKIN started a \(durationMinutes)-minute focus session for \(objective).")
    }
}

struct ProcrastinationFiveMinuteIntent: AppIntent {
    static var title: LocalizedStringResource = "I'm Procrastinating — Start 5 Minutes"
    static var description = IntentDescription("Launch a 5-minute friction-breaker sprint to overcome procrastination.")
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        FocusTimerEngine.shared.startSession(
            objective: "5-Minute Friction-Breaker",
            mode: .pomodoro,
            durationMinutes: 5,
            isStrictMode: false,
            modelContext: nil
        )
        return .result(dialog: "5-minute sprint started. Just take the very first step.")
    }
}

struct LockinAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartFocusIntent(),
            phrases: [
                "Start focus in \(.applicationName)",
                "Lock in with \(.applicationName)"
            ],
            shortTitle: "Start Focus",
            systemImageName: "scope"
        )
        AppShortcut(
            intent: ProcrastinationFiveMinuteIntent(),
            phrases: [
                "I'm procrastinating in \(.applicationName)",
                "Start 5 minute sprint in \(.applicationName)"
            ],
            shortTitle: "5-Min Restart",
            systemImageName: "bolt.fill"
        )
    }
}
