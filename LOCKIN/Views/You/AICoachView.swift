import SwiftUI
import SwiftData

struct AICoachView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @Query(sort: \CoachMessage.timestamp) private var messages: [CoachMessage]
    @Query private var profiles: [UserProfile]
    @Query(sort: \FocusSession.startedAt, order: .reverse) private var sessions: [FocusSession]
    @Query(sort: \WorkoutLog.date, order: .reverse) private var workouts: [WorkoutLog]
    @Query(sort: \AssignmentItem.dueDate) private var assignments: [AssignmentItem]
    @Query(sort: \ExamItem.examDate) private var exams: [ExamItem]
    @Query(sort: \InterventionLog.date, order: .reverse) private var interventions: [InterventionLog]

    @State private var draftMessage = ""

    private let quickPrompts = [
        "I'm procrastinating",
        "How am I doing today?",
        "Help me prep for my exam",
        "Suggest a quick workout"
    ]

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(messages) { msg in
                            HStack {
                                if msg.isUser { Spacer(minLength: 48) }
                                Text(msg.text)
                                    .font(.subheadline)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(msg.isUser ? LockinTheme.mindBlue : LockinTheme.surface(colorScheme))
                                    .foregroundStyle(msg.isUser ? .white : .primary)
                                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                    .id(msg.id)
                                if !msg.isUser { Spacer(minLength: 48) }
                            }
                        }
                    }
                    .padding(16)
                }
                .onChange(of: messages.count) { _, _ in
                    if let last = messages.last {
                        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                    }
                }
            }

            // Quick prompts
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(quickPrompts, id: \.self) { prompt in
                        Button(prompt) {
                            sendMessage(prompt)
                        }
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(LockinTheme.surface(colorScheme))
                        .clipShape(Capsule())
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }

            // Input bar
            HStack(spacing: 10) {
                TextField("Ask your Discipline Coach...", text: $draftMessage)
                    .padding(12)
                    .background(LockinTheme.surface(colorScheme))
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                Button {
                    let text = draftMessage.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !text.isEmpty else { return }
                    draftMessage = ""
                    sendMessage(text)
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(LockinTheme.mindBlue)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
        .background(LockinTheme.background(colorScheme).ignoresSafeArea())
        .navigationTitle("Discipline Coach")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func sendMessage(_ text: String) {
        let cal = Calendar.current
        let todayStudy = sessions.filter { cal.isDateInToday($0.startedAt) }.reduce(0) { $0 + $1.completedSeconds } / 60
        let todayWorkout = workouts.filter { cal.isDateInToday($0.date) }.reduce(0) { $0 + $1.durationMinutes }
        let todayReclaimed = interventions.filter { cal.isDateInToday($0.date) }.reduce(0) { $0 + $1.estimatedMinutesReclaimed }

        let profile = profiles.first
        let snapshot = DisciplineCoachEngine.ContextSnapshot(
            userName: profile?.name ?? "Student",
            personality: profile?.coachPersonality ?? .direct,
            todayStudyMinutes: todayStudy,
            studyGoalMinutes: profile?.dailyStudyGoalMinutes ?? 120,
            todayWorkoutMinutes: todayWorkout,
            pendingAssignments: assignments.filter { !$0.isCompleted },
            upcomingExams: exams,
            reclaimedMinutesToday: todayReclaimed,
            lowEnergyMode: profile?.lowEnergyModeEnabled ?? false
        )

        modelContext.insert(CoachMessage(isUser: true, text: text))
        let reply = DisciplineCoachEngine.generateReply(to: text, context: snapshot)
        modelContext.insert(CoachMessage(isUser: false, text: reply))
        try? modelContext.save()
        LockinHaptics.light()
    }
}
