import SwiftUI
import SwiftData

struct HealthHubView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @Query(sort: \WorkoutLog.date, order: .reverse) private var workouts: [WorkoutLog]
    @Query(sort: \LifestyleEntry.date, order: .reverse) private var lifestyleEntries: [LifestyleEntry]
    @Query private var profiles: [UserProfile]

    @ObservedObject private var healthKit = HealthKitService.shared

    @State private var showExerciseCamera = false
    @State private var selectedExercise: ExerciseType = .pushups
    @State private var sleepHoursInput: Double = 7.5
    @State private var hydrationInput: Double = 2.0
    @State private var restSecondsRemaining: Int = 0
    @State private var restTimer: Timer?

    private var workoutTemplates: [(title: String, subtitle: String, minutes: Int, exercise: ExerciseType)] {
        [
            ("15-Min Dorm Bodyweight", "Push-ups, squats, plank • No equipment", 15, .pushups),
            ("Lower Body & Core Reset", "Squats, lunges, wall sit • Study break", 12, .squats),
            ("Accessible Mobility & Seated", "Seated arm raises & posture reset", 10, .seatedArmRaises),
            ("Cardio Energy Burst", "Jumping jacks & high knees", 10, .jumpingJacks)
        ]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Quick Vision Pose Workout Launcher
                    LockinCard {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Label("On-Device Vision Rep Counter", systemImage: "camera.viewfinder")
                                    .font(.headline)
                                    .foregroundStyle(LockinTheme.bodyGreen)
                                Spacer()
                            }
                            Text("Verify push-ups, squats, planks, or seated exercises locally with Apple Vision — earn +15 Focus Credits per workout.")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Picker("Exercise", selection: $selectedExercise) {
                                ForEach(ExerciseType.allCases) { ex in
                                    Text(ex.rawValue).tag(ex)
                                }
                            }
                            .pickerStyle(.menu)

                            LockinPrimaryButton(
                                title: "Start \(selectedExercise.rawValue) Set (\(selectedExercise.defaultTarget))",
                                systemImage: selectedExercise.systemImage,
                                tint: LockinTheme.bodyGreen
                            ) {
                                showExerciseCamera = true
                            }
                        }
                    }

                    // Built-in Rest Timer
                    LockinCard {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Workout Rest Timer")
                                    .font(.headline)
                                Text(restSecondsRemaining > 0 ? "\(restSecondsRemaining)s remaining" : "Tap to start a 60-second recovery rest")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button(restSecondsRemaining > 0 ? "Stop" : "60s Rest") {
                                if restSecondsRemaining > 0 {
                                    restTimer?.invalidate()
                                    restSecondsRemaining = 0
                                } else {
                                    startRestTimer(seconds: 60)
                                }
                            }
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(LockinTheme.calmTeal.opacity(0.2))
                            .foregroundStyle(LockinTheme.calmTeal)
                            .clipShape(Capsule())
                        }
                    }

                    // Workout Plans (No expensive gym required)
                    VStack(alignment: .leading, spacing: 10) {
                        LockinSectionHeader(title: "Recommended Workouts")
                        VStack(spacing: 10) {
                            ForEach(workoutTemplates, id: \.title) { plan in
                                LockinCard(padding: 14) {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(plan.title).font(.subheadline.weight(.semibold))
                                            Text(plan.subtitle).font(.caption).foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Button("Log \(plan.minutes)m") {
                                            logWorkout(title: plan.title, minutes: plan.minutes)
                                        }
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(LockinTheme.bodyGreen.opacity(0.18))
                                        .foregroundStyle(LockinTheme.bodyGreen)
                                        .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                    }

                    // Sleep & Hydration Check-In
                    LockinCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Daily Lifestyle Check-In")
                                .font(.headline)
                            Stepper(String(format: "Sleep Last Night: %.1f hrs", sleepHoursInput), value: $sleepHoursInput, in: 3...12, step: 0.5)
                            Stepper(String(format: "Hydration: %.1f L", hydrationInput), value: $hydrationInput, in: 0.5...5.0, step: 0.25)

                            LockinPrimaryButton(title: "Save Today's Health Log", systemImage: "heart.fill", tint: LockinTheme.mindBlue) {
                                saveLifestyleCheckIn()
                            }
                        }
                    }

                    // Apple Health Status
                    LockinCard {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Label("Apple Health Sync", systemImage: "heart.text.square.fill")
                                    .font(.headline)
                                    .foregroundStyle(LockinTheme.alertRed)
                                Text(healthKit.isAuthorized ? "Connected • Today's Steps: \(healthKit.todaySteps)" : "Optional native HealthKit sync (requires signed build with HealthKit entitlement).")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if !healthKit.isAuthorized {
                                Button("Connect") {
                                    Task { await healthKit.requestAuthorization() }
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(LockinTheme.mindBlue)
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(LockinTheme.background(colorScheme).ignoresSafeArea())
            .navigationTitle("Health")
            .fullScreenCover(isPresented: $showExerciseCamera) {
                ExerciseUnlockView(
                    exerciseType: selectedExercise,
                    targetReps: selectedExercise.defaultTarget,
                    unlockAppName: "Workout Goal",
                    unlockMinutes: 0
                ) { reps, form in
                    modelContext.insert(
                        WorkoutLog(
                            title: selectedExercise.rawValue,
                            category: "Vision Verified",
                            durationMinutes: max(3, reps / 5),
                            totalReps: reps,
                            formScore: form,
                            source: "workout"
                        )
                    )
                    modelContext.insert(CreditTransaction(title: "Workout: \(selectedExercise.rawValue)", amount: 15))
                    profiles.first?.creditBalance += 15
                    try? modelContext.save()
                }
            }
        }
    }

    private func logWorkout(title: String, minutes: Int) {
        LockinHaptics.success()
        modelContext.insert(WorkoutLog(title: title, durationMinutes: minutes))
        modelContext.insert(CreditTransaction(title: "Workout: \(title)", amount: 15))
        profiles.first?.creditBalance += 15
        try? modelContext.save()
    }

    private func saveLifestyleCheckIn() {
        LockinHaptics.success()
        if let today = lifestyleEntries.first(where: { Calendar.current.isDateInToday($0.date) }) {
            today.sleepHours = sleepHoursInput
            today.hydrationLiters = hydrationInput
        } else {
            modelContext.insert(LifestyleEntry(sleepHours: sleepHoursInput, hydrationLiters: hydrationInput))
        }
        try? modelContext.save()
    }

    private func startRestTimer(seconds: Int) {
        restTimer?.invalidate()
        restSecondsRemaining = seconds
        restTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
            Task { @MainActor in
                if restSecondsRemaining > 1 {
                    restSecondsRemaining -= 1
                } else {
                    restSecondsRemaining = 0
                    LockinHaptics.success()
                    timer.invalidate()
                }
            }
        }
    }
}
