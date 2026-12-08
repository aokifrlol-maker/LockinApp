import SwiftUI
import SwiftData

struct YouHubView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @Query private var profiles: [UserProfile]
    @Query(sort: \CreditTransaction.date, order: .reverse) private var creditLedger: [CreditTransaction]
    @Query private var sessions: [FocusSession]
    @Query private var courses: [Course]
    @Query private var assignments: [AssignmentItem]

    @State private var showResetAlert = false
    @State private var exportedJSON: String?

    private var profile: UserProfile? { profiles.first }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Profile Summary Card
                    if let profile {
                        LockinCard {
                            HStack(spacing: 16) {
                                ZStack {
                                    Circle()
                                        .fill(LockinTheme.mindBlue.opacity(0.2))
                                        .frame(width: 54, height: 54)
                                    Text(String(profile.name.prefix(1)).uppercased())
                                        .font(.title2.bold())
                                        .foregroundStyle(LockinTheme.mindBlue)
                                }
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(profile.name).font(.title3.bold())
                                    Text("\(profile.major) • \(profile.coachPersonality.rawValue) Coach")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                        }
                    }

                    // Primary Navigation Destinations inside You
                    LockinCard(padding: 0) {
                        VStack(spacing: 0) {
                            NavigationLink {
                                AnalyticsView()
                            } label: {
                                menuRow(icon: "chart.xyaxis.line", color: LockinTheme.mindBlue, title: "Analytics & Insights", subtitle: "Measured trends & sleep correlations")
                            }
                            Divider().padding(.leading, 54)
                            NavigationLink {
                                AICoachView()
                            } label: {
                                menuRow(icon: "cpu.fill", color: LockinTheme.calmTeal, title: "On-Device Local AI Coach", subtitle: "Real local LLM • Free & offline")
                            }
                        }
                    }

                    // On-Device Local AI Model Manager
                    LocalAISetupCard()

                    // Focus Credits Economy
                    LockinCard {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Label("Focus Credits", systemImage: "star.circle.fill")
                                    .font(.headline)
                                    .foregroundStyle(LockinTheme.disciplineAmber)
                                Spacer()
                                Text("\(profile?.creditBalance ?? 0) credits")
                                    .font(.headline.monospacedDigit())
                            }
                            Text("Earn 10 credits per 30m study, 15 per workout, 20 per assignment. Redeem intentionally for entertainment access.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if !creditLedger.isEmpty {
                                Divider()
                                ForEach(creditLedger.prefix(4)) { tx in
                                    HStack {
                                        Text(tx.title).font(.caption)
                                        Spacer()
                                        Text(tx.amount >= 0 ? "+\(tx.amount)" : "\(tx.amount)")
                                            .font(.caption.weight(.semibold).monospacedDigit())
                                            .foregroundStyle(tx.amount >= 0 ? LockinTheme.bodyGreen : LockinTheme.disciplineAmber)
                                    }
                                }
                            }
                        }
                    }

                    // Preferences, Appearance & Sustainability Modes
                    if let profile {
                        LockinCard {
                            VStack(alignment: .leading, spacing: 14) {
                                Text("Preferences & Modes")
                                    .font(.headline)

                                Toggle("OLED Dark Mode", isOn: Binding(
                                    get: { profile.prefersDarkMode },
                                    set: { profile.prefersDarkMode = $0; try? modelContext.save() }
                                ))
                                .tint(LockinTheme.mindBlue)

                                Toggle("Recovery / Sick Day Mode", isOn: Binding(
                                    get: { profile.recoveryModeEnabled },
                                    set: { profile.recoveryModeEnabled = $0; try? modelContext.save() }
                                ))
                                .tint(LockinTheme.bodyGreen)

                                Picker("Coach Personality", selection: Binding(
                                    get: { profile.coachPersonality },
                                    set: { profile.coachPersonality = $0; try? modelContext.save() }
                                )) {
                                    ForEach(CoachPersonality.allCases) { p in
                                        Text(p.rawValue).tag(p)
                                    }
                                }
                            }
                        }
                    }

                    // Privacy & Data Ownership
                    LockinCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Privacy & Data Control", systemImage: "hand.raised.fill")
                                .font(.headline)
                                .foregroundStyle(LockinTheme.bodyGreen)
                            Text("All Vision pose estimation runs 100% on-device with zero video saved. Your study, health, and journal records stay locally on your iPhone.")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            HStack(spacing: 12) {
                                Button("Export Data (JSON)") {
                                    exportedJSON = buildExportSummary()
                                }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(LockinTheme.mindBlue)

                                Spacer()

                                Button("Erase All Data", role: .destructive) {
                                    showResetAlert = true
                                }
                                .font(.subheadline.weight(.semibold))
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(LockinTheme.background(colorScheme).ignoresSafeArea())
            .navigationTitle("You")
            .alert("Erase All Local Data?", isPresented: $showResetAlert) {
                Button("Cancel", role: .cancel) {}
                Button("Delete Everything", role: .destructive) {
                    eraseAllData()
                }
            } message: {
                Text("This permanently removes your profile, focus history, courses, and workouts from this device.")
            }
            .sheet(isPresented: Binding(
                get: { exportedJSON != nil },
                set: { if !$0 { exportedJSON = nil } }
            )) {
                NavigationStack {
                    ScrollView {
                        Text(exportedJSON ?? "")
                            .font(.system(.caption, design: .monospaced))
                            .padding()
                    }
                    .navigationTitle("Data Export")
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button("Done") { exportedJSON = nil }
                        }
                    }
                }
            }
        }
    }

    private func menuRow(icon: String, color: Color, title: String, subtitle: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(16)
    }

    private func buildExportSummary() -> String {
        let dict: [String: Any] = [
            "app": "LOCKIN",
            "exportedAt": ISO8601DateFormatter().string(from: Date()),
            "name": profile?.name ?? "",
            "major": profile?.major ?? "",
            "creditBalance": profile?.creditBalance ?? 0,
            "focusSessionCount": sessions.count,
            "courseCount": courses.count,
            "assignmentCount": assignments.count
        ]
        if let data = try? JSONSerialization.data(withJSONObject: dict, options: [.prettyPrinted, .sortedKeys]),
           let str = String(data: data, encoding: .utf8) {
            return str
        }
        return "{}"
    }

    private func eraseAllData() {
        try? modelContext.delete(model: UserProfile.self)
        try? modelContext.delete(model: FocusSession.self)
        try? modelContext.delete(model: BlockingRule.self)
        try? modelContext.delete(model: Course.self)
        try? modelContext.delete(model: AssignmentItem.self)
        try? modelContext.delete(model: ExamItem.self)
        try? modelContext.delete(model: FlashcardItem.self)
        try? modelContext.delete(model: ScheduleBlock.self)
        try? modelContext.delete(model: WorkoutLog.self)
        try? modelContext.delete(model: LifestyleEntry.self)
        try? modelContext.delete(model: CreditTransaction.self)
        try? modelContext.delete(model: InterventionLog.self)
        try? modelContext.delete(model: CoachMessage.self)
        try? modelContext.save()
    }
}
