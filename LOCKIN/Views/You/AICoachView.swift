import SwiftUI
import SwiftData

struct AICoachView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @Query(sort: \CoachMessage.timestamp) private var messages: [CoachMessage]
    @Query private var profiles: [UserProfile]
    @Query(sort: \FocusSession.startedAt, order: .reverse) private var sessions: [FocusSession]
    @Query(sort: \AssignmentItem.dueDate) private var assignments: [AssignmentItem]
    @Query(sort: \ExamItem.examDate) private var exams: [ExamItem]

    @ObservedObject private var llm = LocalLLMService.shared
    @ObservedObject private var gate = AppGateEngine.shared

    @State private var draftMessage = ""

    private let quickPrompts = [
        "I keep trying to open TikTok. Roast me and get me back to work.",
        "Build my study plan for the next 2 hours.",
        "I'm procrastinating on my assignment.",
        "Review my discipline stats today."
    ]

    var body: some View {
        VStack(spacing: 0) {
            if llm.status != .ready {
                ScrollView {
                    VStack(spacing: 16) {
                        LocalAISetupCard()
                        Text("Download the free on-device model once above to unlock real local AI coaching—zero API keys, zero fake scripted replies.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }
                    .padding(16)
                }
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            ForEach(messages) { msg in
                                bubble(text: msg.text, isUser: msg.isUser)
                                    .id(msg.id)
                            }
                            if llm.isGenerating {
                                bubble(
                                    text: llm.streamingReply.isEmpty ? "Thinking on-device..." : llm.streamingReply,
                                    isUser: false
                                )
                                .id("streaming")
                            }
                        }
                        .padding(16)
                    }
                    .onChange(of: messages.count) { _, _ in
                        if let last = messages.last {
                            withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                        }
                    }
                    .onChange(of: llm.streamingReply) { _, _ in
                        proxy.scrollTo("streaming", anchor: .bottom)
                    }
                }

                // Quick prompts
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(quickPrompts, id: \.self) { prompt in
                            Button(prompt) {
                                sendMessage(prompt)
                            }
                            .disabled(llm.isGenerating)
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
                    TextField("Talk to your on-device AI Coach...", text: $draftMessage)
                        .padding(12)
                        .background(LockinTheme.surface(colorScheme))
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .disabled(llm.isGenerating)
                    Button {
                        let text = draftMessage.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !text.isEmpty, !llm.isGenerating else { return }
                        draftMessage = ""
                        sendMessage(text)
                    } label: {
                        Image(systemName: llm.isGenerating ? "hourglass.circle.fill" : "arrow.up.circle.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(llm.isGenerating ? .secondary : LockinTheme.mindBlue)
                    }
                    .disabled(llm.isGenerating)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
        }
        .background(LockinTheme.background(colorScheme).ignoresSafeArea())
        .navigationTitle("Local AI Coach")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func bubble(text: String, isUser: Bool) -> some View {
        HStack {
            if isUser { Spacer(minLength: 48) }
            Text(text)
                .font(.subheadline)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(isUser ? LockinTheme.mindBlue : LockinTheme.surface(colorScheme))
                .foregroundStyle(isUser ? .white : .primary)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            if !isUser { Spacer(minLength: 48) }
        }
    }

    private func sendMessage(_ text: String) {
        let cal = Calendar.current
        let todayStudy = sessions.filter { cal.isDateInToday($0.startedAt) }.reduce(0) { $0 + $1.completedSeconds } / 60
        let profile = profiles.first
        let pendingList = assignments.filter { !$0.isCompleted }.prefix(3).map { "\($0.title) (\($0.courseCode))" }.joined(separator: ", ")
        let examList = exams.prefix(2).map { "\($0.title) (\($0.courseCode))" }.joined(separator: ", ")

        let systemPrompt = """
        You are LOCKIN, an elite personal discipline coach for a college student named \(profile?.name ?? "Student") majoring in \(profile?.major ?? "College").
        Personality: \(profile?.coachPersonality.rawValue ?? "Direct") (\(profile?.coachPersonality.description ?? "")).
        Live user telemetry today:
        - Focus study time: \(todayStudy) / \(profile?.dailyStudyGoalMinutes ?? 120) minutes
        - Push-ups completed to unlock apps today: \(gate.pushupsDoneToday)
        - Times caught trying to open blocked distracting apps today: \(gate.blockedAttemptsToday)
        - Pending assignments: \(pendingList.isEmpty ? "None logged" : pendingList)
        - Upcoming exams: \(examList.isEmpty ? "None logged" : examList)
        Be concise (3-5 sentences max), honest, grounded in their real numbers, and give one concrete action right now.
        """

        modelContext.insert(CoachMessage(isUser: true, text: text))
        try? modelContext.save()
        LockinHaptics.light()

        Task {
            if let reply = await llm.generateReply(systemPrompt: systemPrompt, userPrompt: text) {
                modelContext.insert(CoachMessage(isUser: false, text: reply))
                try? modelContext.save()
            }
        }
    }
}
