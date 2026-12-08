import SwiftUI
import SwiftData

struct TodayDashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @Query private var profiles: [UserProfile]
    @Query(sort: \FocusSession.startedAt, order: .reverse) private var sessions: [FocusSession]
    @Query(sort: \AssignmentItem.dueDate) private var assignments: [AssignmentItem]
    @Query(sort: \ScheduleBlock.startTime) private var scheduleBlocks: [ScheduleBlock]
    @Query(sort: \WorkoutLog.date, order: .reverse) private var workouts: [WorkoutLog]
    @Query(sort: \InterventionLog.date, order: .reverse) private var interventions: [InterventionLog]
    @Query(sort: \LifestyleEntry.date, order: .reverse) private var lifestyleEntries: [LifestyleEntry]

    @ObservedObject private var timerEngine = FocusTimerEngine.shared
    @ObservedObject private var screenTime = ScreenTimeService.shared
    @ObservedObject private var gate = AppGateEngine.shared

    @State private var showShortcutsSetup = false

    let onOpenFocusTab: () -> Void
    let onOpenPlanner: () -> Void
    let onOpenProcrastinationRescue: () -> Void

    private var profile: UserProfile? { profiles.first }

    private var todayStudyMinutes: Int {
        let cal = Calendar.current
        let secs = sessions
            .filter { cal.isDateInToday($0.startedAt) }
            .reduce(0) { $0 + $1.completedSeconds }
        return secs / 60
    }

    private var todayWorkoutMinutes: Int {
        let cal = Calendar.current
        return workouts
            .filter { cal.isDateInToday($0.date) }
            .reduce(0) { $0 + $1.durationMinutes }
    }

    private var todayReclaimedMinutes: Int {
        let cal = Calendar.current
        return interventions
            .filter { cal.isDateInToday($0.date) }
            .reduce(0) { $0 + $1.estimatedMinutesReclaimed }
    }

    private var todayCompletedBlocks: Int {
        let cal = Calendar.current
        return scheduleBlocks.filter { cal.isDateInToday($0.startTime) && $0.isCompleted }.count
    }

    private var mindProgress: Double {
        let goal = Double(profile?.dailyStudyGoalMinutes ?? 120)
        return min(Double(todayStudyMinutes) / max(goal, 1), 1.0)
    }

    private var bodyProgress: Double {
        let goal = Double(profile?.dailyExerciseGoalMinutes ?? 30)
        return min(Double(todayWorkoutMinutes) / max(goal, 1), 1.0)
    }

    private var disciplineProgress: Double {
        let goal = Double(profile?.dailyDisciplineGoalCount ?? 4)
        let completed = todayCompletedBlocks + (todayLifestyle?.morningRoutineDone == true ? 1 : 0)
        return min(Double(completed) / max(goal, 1), 1.0)
    }

    private var todayLifestyle: LifestyleEntry? {
        lifestyleEntries.first { Calendar.current.isDateInToday($0.date) }
    }

    private var nextActionBlock: ScheduleBlock? {
        let now = Date()
        return scheduleBlocks.first { Calendar.current.isDateInToday($0.startTime) && !$0.isCompleted && $0.endTime >= now }
    }

    private var nextAssignment: AssignmentItem? {
        assignments.first { !$0.isCompleted }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let prefix: String
        switch hour {
        case 5..<12: prefix = "Good morning"
        case 12..<17: prefix = "Good afternoon"
        case 17..<22: prefix = "Good evening"
        default: prefix = "Stay sharp"
        }
        if let name = profile?.name, !name.isEmpty {
            return "\(prefix), \(name)"
        }
        return prefix
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    headerSection

                    // Primary question: What should I be doing right now?
                    rightNowCard

                    // Apple Fitness-inspired Mind / Body / Discipline Rings
                    activityRingsCard

                    // Quick Action Strip: Start Focus + I'm Procrastinating
                    HStack(spacing: 12) {
                        LockinPrimaryButton(
                            title: timerEngine.isActive ? "Active: \(timerEngine.formattedRemaining)" : "Start Focus",
                            systemImage: timerEngine.isActive ? "timer" : "play.fill",
                            tint: LockinTheme.mindBlue
                        ) {
                            onOpenFocusTab()
                        }

                        Button {
                            LockinHaptics.medium()
                            onOpenProcrastinationRescue()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "bolt.shield.fill")
                                Text("Stuck?")
                                    .font(.body.weight(.semibold))
                            }
                            .padding(.horizontal, 18)
                            .padding(.vertical, 15)
                            .background(LockinTheme.disciplineAmber.opacity(0.18))
                            .foregroundStyle(LockinTheme.disciplineAmber)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("I'm Procrastinating emergency starter")
                    }

                    // Key Metrics Row (Measured + Estimated clearly separated)
                    metricsStrip

                    // Push-Up Auto-Lock Enforcement Banner
                    pushupEnforcementBanner

                    // Upcoming Deadlines
                    deadlinesCard

                    // Daily Routine Check-in
                    routineCard
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
            .background(LockinTheme.background(colorScheme).ignoresSafeArea())
            .navigationBarHidden(true)
            .sheet(isPresented: $showShortcutsSetup) {
                ShortcutsSetupView()
            }
        }
    }

    private var pushupEnforcementBanner: some View {
        LockinCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Push-Up App Lock", systemImage: "figure.strengthtraining.traditional")
                        .font(.headline)
                        .foregroundStyle(LockinTheme.bodyGreen)
                    Spacer()
                    Button(gate.shortcutsConfigured ? "Edit Setup" : "Set Up Now") {
                        showShortcutsSetup = true
                    }
                    .font(.caption.weight(.bold))
                    .foregroundStyle(LockinTheme.mindBlue)
                }
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(gate.pushupsDoneToday)")
                            .font(.title3.bold().monospacedDigit())
                        Text("Push-Ups Earned")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Divider().frame(height: 28)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(gate.blockedAttemptsToday)")
                            .font(.title3.bold().monospacedDigit())
                            .foregroundStyle(gate.blockedAttemptsToday > 0 ? LockinTheme.alertRed : .primary)
                        Text("App Opens Caught")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("10=30m • 20=1h • 40=2h")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var headerSection: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(Date().formatted(.dateTime.weekday(.wide).month(.abbreviated).day()).uppercased())
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .tracking(0.8)
                Text(greeting)
                    .font(.title.bold())
            }
            Spacer()
            // Focus Credits Pill
            HStack(spacing: 5) {
                Image(systemName: "star.circle.fill")
                    .foregroundStyle(LockinTheme.disciplineAmber)
                Text("\(profile?.creditBalance ?? 0)")
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(LockinTheme.surface(colorScheme))
            .clipShape(Capsule())
        }
    }

    private var rightNowCard: some View {
        LockinCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label(
                        timerEngine.isActive ? "IN FOCUS SESSION" : "RIGHT NOW",
                        systemImage: timerEngine.isActive ? "scope" : "arrow.forward.circle.fill"
                    )
                    .font(.caption.weight(.bold))
                    .foregroundStyle(timerEngine.isActive ? LockinTheme.mindBlue : LockinTheme.bodyGreen)
                    Spacer()
                    if profile?.lowEnergyModeEnabled == true {
                        Text("Low-Energy Mode")
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(LockinTheme.calmTeal.opacity(0.2))
                            .foregroundStyle(LockinTheme.calmTeal)
                            .clipShape(Capsule())
                    }
                }

                if timerEngine.isActive {
                    Text(timerEngine.objective)
                        .font(.title3.weight(.semibold))
                    HStack {
                        Text("\(timerEngine.formattedRemaining) remaining • \(timerEngine.mode.rawValue)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Open Timer", action: onOpenFocusTab)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(LockinTheme.mindBlue)
                    }
                } else if let next = nextActionBlock {
                    Text(next.title)
                        .font(.title3.weight(.semibold))
                    HStack {
                        Text("\(next.startTime.formatted(date: .omitted, time: .shortened)) • \(next.durationMinutes) min • \(next.category.rawValue)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Planner", action: onOpenPlanner)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(LockinTheme.mindBlue)
                    }
                } else if let assignment = nextAssignment {
                    Text("Work on \(assignment.title)")
                        .font(.title3.weight(.semibold))
                    HStack {
                        Text("\(assignment.courseCode) • Due \(assignment.dueDate.formatted(.relative(presentation: .named)))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Start 25m") {
                            timerEngine.startSession(
                                objective: assignment.title,
                                courseName: assignment.courseCode,
                                mode: .assignment,
                                durationMinutes: 25,
                                isStrictMode: false,
                                modelContext: modelContext
                            )
                            onOpenFocusTab()
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(LockinTheme.mindBlue)
                    }
                } else {
                    Text("Clear schedule — set your next intention.")
                        .font(.title3.weight(.semibold))
                    HStack {
                        Text("Add a study block or start a 25-minute focus sprint.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Plan Day", action: onOpenPlanner)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(LockinTheme.mindBlue)
                    }
                }
            }
        }
    }

    private var activityRingsCard: some View {
        LockinCard {
            HStack(spacing: 20) {
                ActivityRingsView(
                    mindProgress: mindProgress,
                    bodyProgress: bodyProgress,
                    disciplineProgress: disciplineProgress,
                    size: 132,
                    lineWidth: 13
                )

                VStack(alignment: .leading, spacing: 12) {
                    ringLegendRow(
                        title: "Mind",
                        value: "\(todayStudyMinutes)/\(profile?.dailyStudyGoalMinutes ?? 120) min",
                        color: LockinTheme.mindBlue
                    )
                    ringLegendRow(
                        title: "Body",
                        value: "\(todayWorkoutMinutes)/\(profile?.dailyExerciseGoalMinutes ?? 30) min",
                        color: LockinTheme.bodyGreen
                    )
                    ringLegendRow(
                        title: "Discipline",
                        value: "\(todayCompletedBlocks)/\(profile?.dailyDisciplineGoalCount ?? 4) done",
                        color: LockinTheme.disciplineAmber
                    )
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func ringLegendRow(title: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Circle().fill(color).frame(width: 8, height: 8)
                Text(title).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            }
            Text(value)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
        }
    }

    private var metricsStrip: some View {
        HStack(spacing: 12) {
            LockinCard(padding: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "hourglass.bottomhalf.filled")
                            .foregroundStyle(LockinTheme.bodyGreen)
                        Spacer()
                        DataProvenanceBadge(kind: .estimated)
                    }
                    Text("\(todayReclaimedMinutes) min")
                        .font(.title3.bold())
                        .monospacedDigit()
                    Text("Time Reclaimed")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            LockinCard(padding: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: screenTime.isShieldActive ? "lock.shield.fill" : "shield")
                            .foregroundStyle(screenTime.isShieldActive ? LockinTheme.mindBlue : .secondary)
                        Spacer()
                        DataProvenanceBadge(kind: .measured)
                    }
                    Text(screenTime.isShieldActive ? screenTime.activeMode.rawValue : "Standby")
                        .font(.title3.bold())
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text("App Shield")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var deadlinesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            LockinSectionHeader(title: "Upcoming Deadlines", trailingTitle: "Planner", action: onOpenPlanner)
            LockinCard {
                let open = assignments.filter { !$0.isCompleted }.prefix(3)
                if open.isEmpty {
                    LockinEmptyStateView(
                        icon: "checkmark.seal",
                        title: "No pending deadlines",
                        message: "Add assignments in Academics to automatically prioritize your week."
                    )
                } else {
                    VStack(spacing: 12) {
                        ForEach(Array(open)) { item in
                            HStack(spacing: 12) {
                                Button {
                                    LockinHaptics.success()
                                    item.isCompleted.toggle()
                                    if item.isCompleted {
                                        let tx = CreditTransaction(title: "Assignment: \(item.title)", amount: 20)
                                        modelContext.insert(tx)
                                        profile?.creditBalance += 20
                                    }
                                    try? modelContext.save()
                                } label: {
                                    Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                                        .font(.title3)
                                        .foregroundStyle(item.isCompleted ? LockinTheme.bodyGreen : .secondary)
                                }
                                .buttonStyle(.plain)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(item.title).font(.subheadline.weight(.semibold))
                                    Text("\(item.courseCode) • \(item.dueDate.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(item.estimatedMinutes)m")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.secondary)
                            }
                            if item.id != open.last?.id { Divider() }
                        }
                    }
                }
            }
        }
    }

    private var routineCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            LockinSectionHeader(title: "Daily Anchor Routines")
            LockinCard {
                VStack(spacing: 12) {
                    routineToggleRow(
                        title: "Morning Routine",
                        subtitle: "Hydrate, sunlight, review top priority before social media",
                        isDone: todayLifestyle?.morningRoutineDone ?? false
                    ) {
                        toggleRoutine(isMorning: true)
                    }
                    Divider()
                    routineToggleRow(
                        title: "Evening Wind-Down",
                        subtitle: "Put phone away 30 min before bedtime",
                        isDone: todayLifestyle?.eveningRoutineDone ?? false
                    ) {
                        toggleRoutine(isMorning: false)
                    }
                }
            }
        }
    }

    private func routineToggleRow(title: String, subtitle: String, isDone: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isDone ? LockinTheme.bodyGreen : .secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text("+5 cr")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(LockinTheme.disciplineAmber)
            }
        }
        .buttonStyle(.plain)
    }

    private func toggleRoutine(isMorning: Bool) {
        LockinHaptics.success()
        let entry: LifestyleEntry
        if let existing = todayLifestyle {
            entry = existing
        } else {
            entry = LifestyleEntry()
            modelContext.insert(entry)
        }
        if isMorning {
            entry.morningRoutineDone.toggle()
            if entry.morningRoutineDone {
                modelContext.insert(CreditTransaction(title: "Morning Routine", amount: 5))
                profile?.creditBalance += 5
            }
        } else {
            entry.eveningRoutineDone.toggle()
            if entry.eveningRoutineDone {
                modelContext.insert(CreditTransaction(title: "Evening Wind-Down", amount: 5))
                profile?.creditBalance += 5
            }
        }
        try? modelContext.save()
    }
}
