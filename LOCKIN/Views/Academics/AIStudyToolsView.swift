import SwiftUI
import SwiftData

struct AIStudyToolsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme

    @Query(sort: \FlashcardItem.nextReviewAt) private var flashcards: [FlashcardItem]

    @State private var selectedTab = 0
    @State private var rawNotes = ""
    @State private var courseCode = "STUDY"
    @State private var summaryPoints: [String] = []
    @State private var feynmanTopic = ""
    @State private var feynmanGuidance = ""
    @State private var showAnswer = false

    private var dueCards: [FlashcardItem] {
        flashcards.filter { $0.nextReviewAt <= Date() }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Picker("Tool", selection: $selectedTab) {
                        Text("Notes → Cards").tag(0)
                        Text("SM-2 Review (\(dueCards.count))").tag(1)
                        Text("Feynman").tag(2)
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
            .navigationTitle("AI Study Lab")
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
                    Text("Paste Lecture Notes or Key Terms")
                        .font(.headline)
                    Text("Format with \"Term: definition\" or bullet points to automatically generate active-recall flashcards and a study summary.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("Course Code (e.g., BIO 101)", text: $courseCode)
                        .padding(10)
                        .background(LockinTheme.elevatedSurface(colorScheme))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    TextEditor(text: $rawNotes)
                        .frame(minHeight: 150)
                        .padding(8)
                        .background(LockinTheme.elevatedSurface(colorScheme))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                    LockinPrimaryButton(title: "Generate Flashcards & Summary", systemImage: "sparkles") {
                        let extracted = AcademicIntelligenceEngine.extractFlashcards(from: rawNotes, courseCode: courseCode)
                        for pair in extracted {
                            modelContext.insert(FlashcardItem(courseCode: courseCode.uppercased(), front: pair.front, back: pair.back))
                        }
                        try? modelContext.save()
                        summaryPoints = AcademicIntelligenceEngine.summarizeNotes(rawNotes)
                        LockinHaptics.success()
                    }
                }
            }

            if !summaryPoints.isEmpty {
                LockinCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Study Summary")
                            .font(.headline)
                        ForEach(summaryPoints, id: \.self) { point in
                            Text(point)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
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
                    message: "You're caught up on SM-2 spaced repetition. Paste new notes to build more cards."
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
            VStack(alignment: .leading, spacing: 14) {
                Text("Feynman Technique Coach")
                    .font(.headline)
                Text("True mastery means explaining an idea simply without hiding behind jargon.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField("Concept (e.g., Backpropagation, ATP Synthase)", text: $feynmanTopic)
                    .padding(12)
                    .background(LockinTheme.elevatedSurface(colorScheme))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                LockinPrimaryButton(title: "Generate Active Recall Prompt", systemImage: "lightbulb.fill") {
                    feynmanGuidance = AcademicIntelligenceEngine.feynmanPrompt(for: feynmanTopic)
                }
                if !feynmanGuidance.isEmpty {
                    Text(feynmanGuidance)
                        .font(.subheadline)
                        .padding(12)
                        .background(LockinTheme.elevatedSurface(colorScheme))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
        }
    }
}
