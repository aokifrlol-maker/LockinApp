import Foundation
import Combine
import ActivityKit
import SwiftData

@MainActor
final class FocusTimerEngine: ObservableObject {
    static let shared = FocusTimerEngine()

    @Published var isActive: Bool = false
    @Published var isPaused: Bool = false
    @Published var objective: String = ""
    @Published var mode: StudySessionMode = .deepWork
    @Published var isStrictMode: Bool = false
    @Published var plannedSeconds: Int = 1500
    @Published var remainingSeconds: Int = 1500
    @Published var interruptions: Int = 0
    @Published var endDate: Date?
    @Published var startedAt: Date?
    @Published var activeSessionID: UUID?

    private var timerCancellable: AnyCancellable?
    private var liveActivity: Activity<FocusActivityAttributes>?
    private let defaults = UserDefaults.standard

    private enum Keys {
        static let isActive = "lockin.timer.isActive"
        static let isPaused = "lockin.timer.isPaused"
        static let objective = "lockin.timer.objective"
        static let mode = "lockin.timer.mode"
        static let isStrictMode = "lockin.timer.isStrictMode"
        static let plannedSeconds = "lockin.timer.plannedSeconds"
        static let remainingSeconds = "lockin.timer.remainingSeconds"
        static let endDate = "lockin.timer.endDate"
        static let startedAt = "lockin.timer.startedAt"
        static let sessionID = "lockin.timer.sessionID"
        static let interruptions = "lockin.timer.interruptions"
    }

    var progress: Double {
        guard plannedSeconds > 0 else { return 0 }
        let elapsed = plannedSeconds - remainingSeconds
        return min(max(Double(elapsed) / Double(plannedSeconds), 0), 1)
    }

    var formattedRemaining: String {
        let mins = remainingSeconds / 60
        let secs = remainingSeconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }

    init() {
        restoreFromDisk()
    }

    func startSession(
        objective: String,
        courseName: String = "",
        mode: StudySessionMode,
        durationMinutes: Int,
        isStrictMode: Bool,
        modelContext: ModelContext?
    ) {
        let total = max(60, durationMinutes * 60)
        let now = Date()
        let targetEnd = now.addingTimeInterval(TimeInterval(total))

        let session = FocusSession(
            objective: objective.isEmpty ? "\(mode.rawValue) Session" : objective,
            courseName: courseName,
            mode: mode,
            plannedSeconds: total,
            isStrictMode: isStrictMode
        )

        if let modelContext {
            modelContext.insert(session)
            try? modelContext.save()
        }

        self.activeSessionID = session.id
        self.objective = session.objective
        self.mode = mode
        self.isStrictMode = isStrictMode
        self.plannedSeconds = total
        self.remainingSeconds = total
        self.startedAt = now
        self.endDate = targetEnd
        self.interruptions = 0
        self.isPaused = false
        self.isActive = true

        persistToDisk()
        startTicking()
        startLiveActivity()

        ScreenTimeService.shared.applyShield(mode: isStrictMode ? .strict : .focus)
        NotificationService.shared.scheduleFocusCompletionNotification(
            objective: self.objective,
            fireDate: targetEnd
        )
        LockinHaptics.medium()
    }

    func pauseSession() {
        guard isActive, !isPaused, !isStrictMode else { return }
        syncRemainingFromWallClock()
        isPaused = true
        endDate = nil
        interruptions += 1
        timerCancellable?.cancel()
        persistToDisk()
        updateLiveActivity()
        LockinHaptics.light()
    }

    func resumeSession() {
        guard isActive, isPaused else { return }
        isPaused = false
        endDate = Date().addingTimeInterval(TimeInterval(remainingSeconds))
        persistToDisk()
        startTicking()
        updateLiveActivity()
        if let endDate {
            NotificationService.shared.scheduleFocusCompletionNotification(objective: objective, fireDate: endDate)
        }
        LockinHaptics.light()
    }

    func completeSession(modelContext: ModelContext?, profile: UserProfile?, emergencyOverride: Bool = false) {
        let completedSec = max(0, plannedSeconds - remainingSeconds)
        let earnedCredits = emergencyOverride ? 0 : Self.calculateCreditsEarned(completedSeconds: completedSec)

        if let modelContext, let activeSessionID {
            let descriptor = FetchDescriptor<FocusSession>(
                predicate: #Predicate { $0.id == activeSessionID }
            )
            if let existing = try? modelContext.fetch(descriptor).first {
                existing.endedAt = Date()
                existing.completedSeconds = completedSec
                existing.interruptions = interruptions
                existing.creditsEarned = earnedCredits
                existing.status = emergencyOverride ? "emergency_override" : (remainingSeconds == 0 ? "completed" : "interrupted")
            }

            if earnedCredits > 0 {
                let tx = CreditTransaction(title: "Focus: \(objective)", amount: earnedCredits)
                modelContext.insert(tx)
                profile?.creditBalance += earnedCredits
            }
            try? modelContext.save()
        }

        timerCancellable?.cancel()
        NotificationService.shared.cancelFocusCompletionNotification()
        ScreenTimeService.shared.clearFocusShieldIfAllowed()
        AmbientSoundEngine.shared.stop()
        endLiveActivity()

        isActive = false
        isPaused = false
        endDate = nil
        startedAt = nil
        activeSessionID = nil
        clearDiskState()

        if !emergencyOverride {
            LockinHaptics.success()
        } else {
            LockinHaptics.warning()
        }
    }

    func handleAppBecameActive(modelContext: ModelContext?, profile: UserProfile?) {
        guard isActive, !isPaused else { return }
        syncRemainingFromWallClock()
        if remainingSeconds <= 0 {
            completeSession(modelContext: modelContext, profile: profile)
        } else {
            startTicking()
            updateLiveActivity()
        }
    }

    nonisolated static func calculateCreditsEarned(completedSeconds: Int) -> Int {
        // 30 minutes of studying = 10 credits (proportional down to 5-min minimum)
        guard completedSeconds >= 300 else { return 0 }
        return max(2, Int(round(Double(completedSeconds) / 180.0)))
    }

    private func startTicking() {
        timerCancellable?.cancel()
        timerCancellable = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self, self.isActive, !self.isPaused else { return }
                self.syncRemainingFromWallClock()
                if self.remainingSeconds % 15 == 0 {
                    self.updateLiveActivity()
                }
            }
    }

    func syncRemainingFromWallClock() {
        guard let endDate else { return }
        let delta = Int(ceil(endDate.timeIntervalSinceNow))
        remainingSeconds = max(0, delta)
    }

    private func persistToDisk() {
        defaults.set(isActive, forKey: Keys.isActive)
        defaults.set(isPaused, forKey: Keys.isPaused)
        defaults.set(objective, forKey: Keys.objective)
        defaults.set(mode.rawValue, forKey: Keys.mode)
        defaults.set(isStrictMode, forKey: Keys.isStrictMode)
        defaults.set(plannedSeconds, forKey: Keys.plannedSeconds)
        defaults.set(remainingSeconds, forKey: Keys.remainingSeconds)
        defaults.set(interruptions, forKey: Keys.interruptions)
        defaults.set(endDate?.timeIntervalSince1970, forKey: Keys.endDate)
        defaults.set(startedAt?.timeIntervalSince1970, forKey: Keys.startedAt)
        defaults.set(activeSessionID?.uuidString, forKey: Keys.sessionID)
    }

    private func restoreFromDisk() {
        guard defaults.bool(forKey: Keys.isActive) else { return }
        isActive = true
        isPaused = defaults.bool(forKey: Keys.isPaused)
        objective = defaults.string(forKey: Keys.objective) ?? "Focus Session"
        mode = StudySessionMode(rawValue: defaults.string(forKey: Keys.mode) ?? "") ?? .deepWork
        isStrictMode = defaults.bool(forKey: Keys.isStrictMode)
        plannedSeconds = max(60, defaults.integer(forKey: Keys.plannedSeconds))
        remainingSeconds = defaults.integer(forKey: Keys.remainingSeconds)
        interruptions = defaults.integer(forKey: Keys.interruptions)
        if let endTs = defaults.object(forKey: Keys.endDate) as? Double {
            endDate = Date(timeIntervalSince1970: endTs)
        }
        if let startTs = defaults.object(forKey: Keys.startedAt) as? Double {
            startedAt = Date(timeIntervalSince1970: startTs)
        }
        if let uuidStr = defaults.string(forKey: Keys.sessionID) {
            activeSessionID = UUID(uuidString: uuidStr)
        }
        if !isPaused {
            syncRemainingFromWallClock()
            if remainingSeconds > 0 {
                startTicking()
            }
        }
    }

    private func clearDiskState() {
        [Keys.isActive, Keys.isPaused, Keys.objective, Keys.mode, Keys.isStrictMode,
         Keys.plannedSeconds, Keys.remainingSeconds, Keys.endDate, Keys.startedAt,
         Keys.sessionID, Keys.interruptions].forEach { defaults.removeObject(forKey: $0) }
    }

    // MARK: - ActivityKit Live Activities

    private func startLiveActivity() {
        guard ActivityAuthorizationInfo().areActivitiesEnabled, let endDate else { return }
        let attributes = FocusActivityAttributes(
            objective: objective,
            modeName: mode.rawValue,
            totalSeconds: plannedSeconds
        )
        let state = FocusActivityAttributes.ContentState(
            endTime: endDate,
            remainingSeconds: remainingSeconds,
            progress: progress,
            isPaused: isPaused,
            isStrictMode: isStrictMode
        )
        let content = ActivityContent(state: state, staleDate: endDate.addingTimeInterval(60))
        liveActivity = try? Activity<FocusActivityAttributes>.request(
            attributes: attributes,
            content: content,
            pushType: nil
        )
    }

    private func updateLiveActivity() {
        guard let liveActivity else { return }
        let targetEnd = endDate ?? Date().addingTimeInterval(TimeInterval(remainingSeconds))
        let state = FocusActivityAttributes.ContentState(
            endTime: targetEnd,
            remainingSeconds: remainingSeconds,
            progress: progress,
            isPaused: isPaused,
            isStrictMode: isStrictMode
        )
        Task {
            await liveActivity.update(ActivityContent(state: state, staleDate: targetEnd.addingTimeInterval(60)))
        }
    }

    private func endLiveActivity() {
        guard let liveActivity else { return }
        let finalState = FocusActivityAttributes.ContentState(
            endTime: Date(),
            remainingSeconds: 0,
            progress: 1.0,
            isPaused: false,
            isStrictMode: false
        )
        Task {
            await liveActivity.end(ActivityContent(state: finalState, staleDate: nil), dismissalPolicy: .immediate)
        }
        self.liveActivity = nil
    }
}
