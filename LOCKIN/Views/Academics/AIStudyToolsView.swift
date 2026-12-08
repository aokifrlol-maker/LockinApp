import SwiftUI
import SwiftData

struct AIStudyToolsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @Query(sort: \FlashcardItem.nextReviewAt) private var flashcards: [FlashcardItem]
    @ObservedObject private var llm = LocalLLMService.shared

    @State private var selectedTab = 0
    @State private var rawNotes = ""
    @State private var courseCode = "STUDY"
    @State private var aiSummaryOutput = ""
    @State private var feynmanTopic = ""
    @State private var feynmanExplanation = ""
    @State private var feynmanFeedback = ""
    @State private var showAnswer = false

    private var dueCards: [FlashcardItem] {
        flashcards.filter { $0.nextReviewAt <= Date() }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if llm.status != .ready {
                        LocalAISetupCard()
                    }

                    Picker("Tool", selection: $selectedTab) {
                        Text("Notes → AI").tag(0)
                        Text("SM-2 (\(dueCards.count))").tag(1)
                        Text("Feynman Grader").tag(2)
                    }
                    .pickerStyle(.segmented)

                    if selectedTab == 0 {
                        notesImporterSection
                    } else if selectedTab == 1 {
                        spacedRepetitionSection
                    } else {
                        feynmanSection
                    }
                }
                .padding(20)
            }
            .background(LockinTheme.background(colorScheme).ignoresSafeArea())
            .navigationTitle("Local AI Study Lab")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var notesImporterSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            LockinCard {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Paste Lecture Notes or Textbook Excerpt")
                        .font(.headline)
                    Text("Your on-device LLM generates real Q&A flashcards and a tight exam summary.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("Course Code (e.g., BIO 101)", text: $courseCode)
                        .padding(10)
                        .background(LockinTheme.elevatedSurface(colorScheme))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    TextEditor(text: $rawNotes)
                        .frame(minHeight: 140)
                        .padding(8)
                        .background(LockinTheme.elevatedSurface(colorScheme))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    LockinPrimaryButton(
                        title: llm.isGenerating ? "Generating on-device..." : "Generate AI Flashcards & Summary",
                        systemImage: "sparkles",
                        isDisabled: llm.status != .ready || llm.isGenerating || rawNotes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    ) {
                        runLocalStudyGeneration()
                    }
                }
            }

            if !aiSummaryOutput.isEmpty || llm.isGenerating {
                LockinCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("AI Study Output")
                            .font(.headline)
                        Text(llm.isGenerating ? llm.streamingReply : aiSummaryOutput)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var spacedRepetitionSection: some View {
        LockinCard(padding: 22) {
            if let card = dueCards.first {
                VStack(spacing: 18) {
                    HStack {
                        Text(card.courseCode)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(LockinTheme.mindBlue)
                        Spacer()
                        Text("\(dueCards.count) due")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Text(card.front)
                        .font(.title3.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .padding(.vertical, 12)

                    if showAnswer {
                        Divider()
                        Text(card.back)
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)

                        HStack(spacing: 10) {
                            reviewButton("Again", quality: 1, color: LockinTheme.alertRed, card: card)
                            reviewButton("Good", quality: 4, color: LockinTheme.mindBlue, card: card)
                            reviewButton("Easy", quality: 5, color: LockinTheme.bodyGreen, card: card)
                        }
                    } else {
                        LockinPrimaryButton(title: "Reveal Answer", systemImage: "eye") {
                            showAnswer = true
                        }
                    }
                }
            } else {
                LockinEmptyStateView(
                    icon: "checkmark.seal.fill",
                    title: "All reviews complete",
                    message: "Paste lecture notes in Notes → AI to build new SM-2 flashcards."
                )
            }
        }
    }

    private func reviewButton(_ title: String, quality: Int, color: Color, card: FlashcardItem) -> some View {
        Button {
            AcademicIntelligenceEngine.applySM2Review(card: card, quality: quality)
            try? modelContext.save()
            showAnswer = false
            LockinHaptics.light()
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(color.opacity(0.2))
                .foregroundStyle(color)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    private var feynmanSection: some View {
        LockinCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Real AI Feynman Grader")
                    .font(.headline)
                Text("Explain a concept in your own words. The local AI grades your accuracy and points out exact gaps.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField("Concept (e.g., Mitosis, Big-O Notation)", text: $feynmanTopic)
                    .padding(12)
                    .background(LockinTheme.elevatedSurface(colorScheme))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                TextEditor(text: $feynmanExplanation)
                    .frame(minHeight: 110)
                    .padding(8)
                    .background(LockinTheme.elevatedSurface(colorScheme))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                LockinPrimaryButton(
                    title: llm.isGenerating ? "Grading on-device..." : "Grade My Explanation",
                    systemImage: "checkmark.seal.fill",
                    isDisabled: llm.status != .ready || llm.isGenerating || feynmanTopic.isEmpty || feynmanExplanation.isEmpty
                ) {
                    Task {
                        let sys = "You are a strict university tutor. Grade the student's Feynman explanation out of 10, list what they got right, and clearly correct any gaps or inaccuracies in under 120 words."
                        let prompt = "Concept: \(feynmanTopic)\nStudent explanation: \(feynmanExplanation)"
                        if let res = await llm.generateReply(systemPrompt: sys, userPrompt: prompt, resetHistory: true) {
                            feynmanFeedback = res
                        }
                    }
                }
                if !feynmanFeedback.isEmpty || llm.isGenerating {
                    Text(llm.isGenerating ? llm.streamingReply : feynmanFeedback)
                        .font(.subheadline)
                        .padding(12)
                        .background(LockinTheme.elevatedSurface(colorScheme))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
    }

    private func runLocalStudyGeneration() {
        let notes = rawNotes
        let code = courseCode.uppercased()
        Task {
            let sys = """
            You are an academic study assistant. Given lecture notes, output 4 active-recall flashcards strictly in this format, one per line:
            Q: <concise question> | A: <concise answer>
            Then add a 2-sentence key takeaway.
            """
            if let output = await llm.generateReply(systemPrompt: sys, userPrompt: notes, resetHistory: true) {
                aiSummaryOutput = output
                let lines = output.components(separatedBy: .newlines)
                var added = 0
                for line in lines where line.contains("|") {
                    let parts = line.components(separatedBy: "|")
                    if parts.count >= 2 {
                        let q = parts[0].replacingOccurrences(of: "Q:", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
                        let a = parts[1].replacingOccurrences(of: "A:", with: "").trimmingCharacters(in: .whitespacesAndNewlines)
                        if q.count > 4 && a.count > 4 {
                            modelContext.insert(FlashcardItem(courseCode: code, front: q, back: a))
                            added += 1
                        }
                    }
                }
                if added > 0 {
                    try? modelContext.save()
                    LockinHaptics.success()
                }
            }
        }
    }
}
