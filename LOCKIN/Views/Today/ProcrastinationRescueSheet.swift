import SwiftUI
import SwiftData

struct ProcrastinationRescueSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @Query(sort: \AssignmentItem.dueDate) private var assignments: [AssignmentItem]
    @Query private var profiles: [UserProfile]

    let onStartFiveMinuteSprint: () -> Void

    @State private var customTinyStep: String = ""

    private var topAssignment: AssignmentItem? {
        assignments.first { !$0.isCompleted }
    }

    private var suggestedMicroStep: String {
        if let top = topAssignment {
            return "Open \(top.title) (\(top.courseCode)) and write just the first 3 bullet points or solve Problem #1."
        }
        return "Open your notes, clear your desk, and review one concept for 5 minutes."
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("NO SHAME. JUST START.")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(LockinTheme.disciplineAmber)
                            .tracking(1.2)
                        Text("I'm Procrastinating")
                            .font(.largeTitle.bold())
                        Text("You don't need motivation to finish everything. You only need 5 minutes to cross the activation threshold.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    LockinCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Your One Small Step", systemImage: "target")
                                .font(.headline)
                                .foregroundStyle(LockinTheme.mindBlue)
                            Text(suggestedMicroStep)
                                .font(.body)
                            TextField("Or type your own tiny 5-minute action...", text: $customTinyStep)
                                .padding(12)
                                .background(LockinTheme.elevatedSurface(colorScheme))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                    }

                    LockinPrimaryButton(
                        title: "Start 5-Minute Friction-Breaker",
                        systemImage: "bolt.fill",
                        tint: LockinTheme.mindBlue
                    ) {
                        let objective = customTinyStep.trimmingCharacters(in: .whitespaces).isEmpty
                            ? (topAssignment?.title ?? "5-Minute Restart")
                            : customTinyStep
                        FocusTimerEngine.shared.startSession(
                            objective: objective,
                            courseName: topAssignment?.courseCode ?? "",
                            mode: .pomodoro,
                            durationMinutes: 5,
                            isStrictMode: false,
                            modelContext: modelContext
                        )
                        dismiss()
                        onStartFiveMinuteSprint()
                    }

                    // Low-Energy Mode toggle for exhausted/overwhelmed days
                    if let profile = profiles.first {
                        LockinCard {
                            Toggle(isOn: Binding(
                                get: { profile.lowEnergyModeEnabled },
                                set: { newValue in
                                    profile.lowEnergyModeEnabled = newValue
                                    try? modelContext.save()
                                }
                            )) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Low-Energy Mode")
                                        .font(.headline)
                                    Text("Cuts session targets to 15-minute blocks and swaps intense workouts for gentle mobility or rest.")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .tint(LockinTheme.calmTeal)
                        }
                    }
                }
                .padding(20)
            }
            .background(LockinTheme.background(colorScheme).ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}
