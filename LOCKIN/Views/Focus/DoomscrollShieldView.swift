import SwiftUI
import SwiftData

struct DoomscrollShieldView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Query private var profiles: [UserProfile]

    let rule: BlockingRule

    @State private var intentionText = ""
    @State private var breathCountdown = 5
    @State private var showExerciseUnlock = false
    @State private var breathingDone = false

    private let creditCost = 10

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 8) {
                        Image(systemName: "hand.raised.shield.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(LockinTheme.mindBlue)
                        Text("Earn your screen time.")
                            .font(.title.bold())
                        Text("What are you opening \(rule.appName) for?")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 12)

                    // Intentional Pause Breathing Timer
                    if !breathingDone {
                        LockinCard {
                            VStack(spacing: 10) {
                                Text("Take one slow breath before deciding")
                                    .font(.subheadline.weight(.medium))
                                Text("\(breathCountdown)s")
                                    .font(.system(size: 34, weight: .bold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(LockinTheme.calmTeal)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .onAppear { startBreathTimer() }
                    }

                    LockinCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("State your intention (optional)")
                                .font(.subheadline.weight(.semibold))
                            TextField("e.g., Reply to one classmate message", text: $intentionText)
                                .padding(12)
                                .background(LockinTheme.elevatedSurface(colorScheme))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    // Primary healthy action: resist & reclaim time
                    LockinPrimaryButton(
                        title: "Close & Return to What Matters",
                        systemImage: "checkmark.circle.fill",
                        tint: LockinTheme.bodyGreen
                    ) {
                        rule.blockedAttemptsToday += 1
                        modelContext.insert(
                            InterventionLog(
                                appName: rule.appName,
                                triggerReason: intentionText.isEmpty ? "Paused at shield" : intentionText,
                                outcome: "resisted",
                                estimatedMinutesReclaimed: 15
                            )
                        )
                        try? modelContext.save()
                        LockinHaptics.success()
                        dismiss()
                    }

                    // Exercise-to-Unlock option
                    LockinPrimaryButton(
                        title: "Complete \(rule.targetReps) \(rule.exerciseType.rawValue) for \(rule.unlockMinutes)m",
                        systemImage: rule.exerciseType.systemImage,
                        tint: LockinTheme.mindBlue,
                        isDisabled: !breathingDone
                    ) {
                        showExerciseUnlock = true
                    }

                    // Focus Credits Redemption option
                    if let profile = profiles.first, profile.creditBalance >= creditCost {
                        Button {
                            profile.creditBalance -= creditCost
                            rule.unlockedUntil = Date().addingTimeInterval(TimeInterval(rule.unlockMinutes * 60))
                            modelContext.insert(CreditTransaction(title: "Unlocked \(rule.appName)", amount: -creditCost))
                            modelContext.insert(
                                InterventionLog(
                                    appName: rule.appName,
                                    triggerReason: intentionText,
                                    outcome: "credit_unlocked",
                                    estimatedMinutesReclaimed: 0
                                )
                            )
                            try? modelContext.save()
                            LockinHaptics.light()
                            dismiss()
                        } label: {
                            Text("Redeem \(creditCost) Focus Credits (Balance: \(profile.creditBalance))")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(LockinTheme.disciplineAmber)
                        }
                        .disabled(!breathingDone)
                    }
                }
                .padding(20)
            }
            .background(LockinTheme.background(colorScheme).ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }
                }
            }
            .fullScreenCover(isPresented: $showExerciseUnlock) {
                ExerciseUnlockView(
                    exerciseType: rule.exerciseType,
                    targetReps: rule.targetReps,
                    unlockAppName: rule.appName,
                    unlockMinutes: rule.unlockMinutes
                ) { completedReps, avgForm in
                    rule.unlockedUntil = Date().addingTimeInterval(TimeInterval(rule.unlockMinutes * 60))
                    modelContext.insert(
                        WorkoutLog(
                            title: "\(rule.exerciseType.rawValue) Unlock",
                            category: "Exercise-to-Unlock",
                            durationMinutes: max(1, completedReps / 10),
                            totalReps: completedReps,
                            formScore: avgForm,
                            source: "exercise_unlock"
                        )
                    )
                    modelContext.insert(
                        InterventionLog(
                            appName: rule.appName,
                            triggerReason: intentionText,
                            outcome: "exercise_unlocked",
                            estimatedMinutesReclaimed: 10
                        )
                    )
                    try? modelContext.save()
                    dismiss()
                }
            }
        }
    }

    private func startBreathTimer() {
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
            Task { @MainActor in
                if breathCountdown > 1 {
                    breathCountdown -= 1
                } else {
                    breathCountdown = 0
                    breathingDone = true
                    timer.invalidate()
                }
            }
        }
    }
}
