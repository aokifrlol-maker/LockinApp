import SwiftUI
import SwiftData

struct OnboardingFlowView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    let onComplete: () -> Void

    @State private var step = 0
    @State private var name = ""
    @State private var ageRange = "18–22"
    @State private var major = ""
    @State private var academicGoal = "Raise GPA & stop last-minute cramming"
    @State private var studyGoalMinutes = 120
    @State private var screenTimeHours = 5.0
    @State private var selectedApps: Set<String> = ["TikTok", "Instagram", "YouTube"]
    @State private var bedtimeHour = 23
    @State private var wakeHour = 7
    @State private var fitnessLevel = "Intermediate"
    @State private var physicalLimitations = "None"
    @State private var preferredWorkout = "Bodyweight & Strength"
    @State private var biggestStruggle = "Phone checking before starting tasks"
    @State private var coachPersonality: CoachPersonality = .direct
    @State private var shortTermGoal = "Complete assignments 24 hours early"
    @State private var longTermGoal = "Build consistent daily discipline"

    private let appChoices = ["TikTok", "Instagram", "Snapchat", "YouTube", "Reddit", "X", "Games", "Netflix"]
    private let ageChoices = ["Under 18", "18–22", "23–26", "27+"]
    private let struggleChoices = [
        "Phone checking before starting tasks",
        "Late-night doomscrolling",
        "Procrastinating until deadlines",
        "Inconsistent workouts & sleep",
        "Difficulty staying focused past 15 minutes"
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                LockinTheme.background(colorScheme).ignoresSafeArea()

                VStack(spacing: 0) {
                    // Subtle progress bar
                    ProgressView(value: Double(step + 1), total: 5.0)
                        .tint(LockinTheme.mindBlue)
                        .padding(.horizontal, 24)
                        .padding(.top, 12)

                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            switch step {
                            case 0: welcomeStep
                            case 1: academicStep
                            case 2: distractionStep
                            case 3: healthStep
                            default: planPreviewStep
                            }
                        }
                        .padding(24)
                    }

                    // Footer navigation
                    VStack(spacing: 12) {
                        LockinPrimaryButton(
                            title: step == 4 ? "Activate My System" : "Continue",
                            systemImage: step == 4 ? "checkmark.shield.fill" : "arrow.right"
                        ) {
                            if step < 4 {
                                withAnimation(.spring(response: 0.38, dampingFraction: 0.85)) {
                                    step += 1
                                }
                            } else {
                                saveProfileAndSeedStarterSystem()
                            }
                        }

                        if step > 0 {
                            Button("Back") {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                                    step -= 1
                                }
                            }
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 16)
                }
            }
        }
    }

    private var welcomeStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("LOCKIN")
                    .font(.caption.weight(.bold))
                    .tracking(3)
                    .foregroundStyle(LockinTheme.mindBlue)
                Text("Take back control.")
                    .font(.system(size: 36, weight: .bold, design: .default))
                Text("Less reliance on willpower. An environment built to make focused work easy and distractions deliberate.")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            .padding(.top, 16)

            LockinCard {
                VStack(alignment: .leading, spacing: 14) {
                    Text("First, what should we call you?")
                        .font(.headline)
                    TextField("Your name", text: $name)
                        .textFieldStyle(.plain)
                        .padding(12)
                        .background(LockinTheme.elevatedSurface(colorScheme))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    Text("Age range")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)

                    Picker("Age range", selection: $ageRange) {
                        ForEach(ageChoices, id: \.self) { Text($0).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }
            }

            LockinCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Coach tone")
                        .font(.headline)
                    ForEach(CoachPersonality.allCases) { tone in
                        Button {
                            LockinHaptics.light()
                            coachPersonality = tone
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(tone.rawValue)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Text(tone.description)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: coachPersonality == tone ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(coachPersonality == tone ? LockinTheme.mindBlue : .secondary)
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var academicStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Academics & Focus")
                    .font(.title.bold())
                Text("LOCKIN calibrates your Mind ring and study sessions around your real workload.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            LockinCard {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Major or Field of Study")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                    TextField("e.g., Computer Science, Biology, Finance", text: $major)
                        .padding(12)
                        .background(LockinTheme.elevatedSurface(colorScheme))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    Text("Primary Academic Goal")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                    TextField("Your academic target", text: $academicGoal)
                        .padding(12)
                        .background(LockinTheme.elevatedSurface(colorScheme))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Daily Study Target")
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Text("\(studyGoalMinutes) min")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(LockinTheme.mindBlue)
                        }
                        Slider(value: Binding(
                            get: { Double(studyGoalMinutes) },
                            set: { studyGoalMinutes = Int($0) }
                        ), in: 30...360, step: 15)
                        .tint(LockinTheme.mindBlue)
                    }
                }
            }

            LockinCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Biggest current struggle")
                        .font(.headline)
                    ForEach(struggleChoices, id: \.self) { struggle in
                        Button {
                            LockinHaptics.light()
                            biggestStruggle = struggle
                        } label: {
                            HStack {
                                Text(struggle)
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if biggestStruggle == struggle {
                                    Image(systemName: "checkmark")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(LockinTheme.mindBlue)
                                }
                            }
                            .padding(.vertical, 6)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var distractionStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Distraction Profile")
                    .font(.title.bold())
                Text("Select the apps that cost you the most time. Emergency, Phone, Messages, and Health apps are never blocked.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            LockinCard {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Estimated daily screen time")
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Text(String(format: "%.1f hrs", screenTimeHours))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(LockinTheme.disciplineAmber)
                    }
                    Slider(value: $screenTimeHours, in: 1...12, step: 0.5)
                        .tint(LockinTheme.disciplineAmber)
                }
            }

            LockinCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Apps to guard with Exercise-to-Unlock")
                        .font(.headline)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 10)], spacing: 10) {
                        ForEach(appChoices, id: \.self) { app in
                            let isSelected = selectedApps.contains(app)
                            Button {
                                LockinHaptics.light()
                                if isSelected {
                                    selectedApps.remove(app)
                                } else {
                                    selectedApps.insert(app)
                                }
                            } label: {
                                Text(app)
                                    .font(.subheadline.weight(.medium))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(isSelected ? LockinTheme.mindBlue.opacity(0.22) : LockinTheme.elevatedSurface(colorScheme))
                                    .foregroundStyle(isSelected ? LockinTheme.mindBlue : .primary)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .strokeBorder(isSelected ? LockinTheme.mindBlue : .clear, lineWidth: 1.2)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var healthStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Sleep & Physical Health")
                    .font(.title.bold())
                Text("Exercise is an energizing incentive—never a punishment. Tell us about any physical limits so challenges stay safe.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            LockinCard {
                VStack(alignment: .leading, spacing: 14) {
                    Stepper("Target Bedtime: \(formatHour(bedtimeHour))", value: $bedtimeHour, in: 20...24)
                    Stepper("Target Wake Time: \(formatHour(wakeHour))", value: $wakeHour, in: 4...11)
                    Divider()
                    Picker("Fitness Experience", selection: $fitnessLevel) {
                        Text("Beginner").tag("Beginner")
                        Text("Intermediate").tag("Intermediate")
                        Text("Advanced").tag("Advanced")
                    }
                    .pickerStyle(.segmented)

                    Text("Physical limitations or injuries (optional)")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                    TextField("None, knee recovery, wrist pain, etc.", text: $physicalLimitations)
                        .padding(12)
                        .background(LockinTheme.elevatedSurface(colorScheme))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
    }

    private var planPreviewStep: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Your Discipline Plan")
                    .font(.title.bold())
                Text("Built from your answers. Permissions (Camera, Notifications, Health, Screen Time) are requested only when you use each feature.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            LockinCard {
                VStack(alignment: .leading, spacing: 14) {
                    planRow(icon: "brain.head.profile", color: LockinTheme.mindBlue, title: "Mind Ring", detail: "\(studyGoalMinutes) min/day focused study toward \(major.isEmpty ? "your courses" : major)")
                    Divider()
                    planRow(icon: "figure.strengthtraining.traditional", color: LockinTheme.bodyGreen, title: "Body Ring", detail: "30 min movement + \(fitnessLevel) Exercise-to-Unlock challenges")
                    Divider()
                    planRow(icon: "lock.shield.fill", color: LockinTheme.disciplineAmber, title: "Distraction Shield", detail: "\(selectedApps.count) guarded apps • Sleep guard at \(formatHour(bedtimeHour))")
                    Divider()
                    planRow(icon: "person.wave.2.fill", color: LockinTheme.calmTeal, title: "AI Discipline Coach", detail: "\(coachPersonality.rawValue) mode • Tailored to overcome \(biggestStruggle.lowercased())")
                }
            }
        }
    }

    private func planRow(icon: String, color: Color, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func formatHour(_ hour: Int) -> String {
        let normalized = hour % 24
        let suffix = normalized >= 12 ? "PM" : "AM"
        let display = normalized == 0 ? 12 : (normalized > 12 ? normalized - 12 : normalized)
        return "\(display):00 \(suffix)"
    }

    private func saveProfileAndSeedStarterSystem() {
        let profile = UserProfile(
            name: name.trimmingCharacters(in: .whitespaces).isEmpty ? "Student" : name.trimmingCharacters(in: .whitespaces),
            ageRange: ageRange,
            major: major.isEmpty ? "General Studies" : major,
            academicGoal: academicGoal,
            dailyStudyGoalMinutes: studyGoalMinutes,
            dailyExerciseGoalMinutes: 30,
            dailyDisciplineGoalCount: 4,
            averageScreenTimeHours: screenTimeHours,
            distractingApps: Array(selectedApps).sorted(),
            bedtimeHour: bedtimeHour % 24,
            wakeHour: wakeHour,
            fitnessLevel: fitnessLevel,
            physicalLimitations: physicalLimitations.isEmpty ? "None" : physicalLimitations,
            preferredWorkout: preferredWorkout,
            biggestStruggle: biggestStruggle,
            accountabilityLevel: "High",
            shortTermGoal: shortTermGoal,
            longTermGoal: longTermGoal,
            coachPersonality: coachPersonality,
            onboardingCompleted: true
        )
        modelContext.insert(profile)

        // Seed blocking rules from the user's own onboarding selection
        let defaultExercise: ExerciseType = physicalLimitations.lowercased() != "none" && !physicalLimitations.isEmpty ? .seatedArmRaises : .pushups
        for app in selectedApps.sorted() {
            modelContext.insert(
                BlockingRule(
                    appName: app,
                    category: app == "Games" ? "Games" : "Social",
                    isBlocked: true,
                    requireExerciseToUnlock: true,
                    exerciseType: defaultExercise,
                    targetReps: fitnessLevel == "Beginner" ? 10 : 15,
                    unlockMinutes: 10,
                    dailyLimitMinutes: 30
                )
            )
        }

        // Welcome message from the AI Discipline Coach
        let welcome = CoachMessage(
            isUser: false,
            text: "System initialized, \(profile.name). Your Mind target is \(studyGoalMinutes) min/day and \(selectedApps.count) distracting apps are queued for intentional guardrails. Add your first course or start a 25-minute Focus session whenever you're ready."
        )
        modelContext.insert(welcome)

        try? modelContext.save()
        LockinHaptics.success()
        onComplete()
    }
}
