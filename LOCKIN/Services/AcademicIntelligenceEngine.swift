import Foundation

enum AcademicIntelligenceEngine {
    /// Standard 4.0 GPA calculation weighted by course credits.
    static func calculateGPA(courses: [Course]) -> Double {
        let totalCredits = courses.reduce(0.0) { $0 + max(0, $1.credits) }
        guard totalCredits > 0 else { return 0.0 }
        let weightedPoints = courses.reduce(0.0) { sum, course in
            sum + (gradePoints(for: course.currentGradePercent) * max(0, course.credits))
        }
        return (weightedPoints / totalCredits * 100).rounded() / 100
    }

    static func gradePoints(for percent: Double) -> Double {
        switch percent {
        case 93...: return 4.0
        case 90..<93: return 3.7
        case 87..<90: return 3.3
        case 83..<87: return 3.0
        case 80..<83: return 2.7
        case 77..<80: return 2.3
        case 73..<77: return 2.0
        case 70..<73: return 1.7
        case 67..<70: return 1.3
        case 63..<67: return 1.0
        default: return 0.0
        }
    }

    /// SuperMemo SM-2 Spaced Repetition Algorithm (quality: 0...5).
    static func applySM2Review(card: FlashcardItem, quality: Int, now: Date = Date()) {
        let q = min(max(quality, 0), 5)
        if q < 3 {
            card.repetitions = 0
            card.intervalDays = 1
        } else {
            switch card.repetitions {
            case 0: card.intervalDays = 1
            case 1: card.intervalDays = 6
            default: card.intervalDays = max(1, Int(round(Double(card.intervalDays) * card.easeFactor)))
            }
            card.repetitions += 1
        }

        let delta = 0.1 - Double(5 - q) * (0.08 + Double(5 - q) * 0.02)
        card.easeFactor = max(1.3, card.easeFactor + delta)
        card.nextReviewAt = Calendar.current.date(byAdding: .day, value: card.intervalDays, to: now) ?? now.addingTimeInterval(86400)
    }

    /// Generates active-recall flashcards and key-point summaries from user-supplied lecture notes.
    static func extractFlashcards(from rawNotes: String, courseCode: String) -> [(front: String, back: String)] {
        let lines = rawNotes
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.count > 12 }

        var cards: [(String, String)] = []
        for line in lines {
            if let colonRange = line.range(of: ":") {
                let term = String(line[..<colonRange.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
                let def = String(line[colonRange.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                if term.count >= 2 && def.count >= 8 {
                    cards.append(("Explain: \(term)", def))
                    continue
                }
            }
            if let dashRange = line.range(of: " - ") {
                let term = String(line[..<dashRange.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
                let def = String(line[dashRange.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
                if term.count >= 2 && def.count >= 8 {
                    cards.append(("What is \(term)?", def))
                    continue
                }
            }
        }

        if cards.isEmpty && !lines.isEmpty {
            for (idx, sentence) in lines.prefix(5).enumerated() {
                cards.append(("Key Concept #\(idx + 1) (\(courseCode)) — Recall the main mechanism:", sentence))
            }
        }
        return cards
    }

    static func summarizeNotes(_ rawNotes: String) -> [String] {
        rawNotes
            .components(separatedBy: CharacterSet(charactersIn: "\n."))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.count > 20 }
            .prefix(5)
            .map { "• \($0)" }
    }

    static func feynmanPrompt(for topic: String) -> String {
        let clean = topic.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else {
            return "Enter a concept you're studying, then explain it in plain language without jargon."
        }
        return "Feynman Check for \"\(clean)\":\n1. Explain \(clean) as if teaching a curious 12-year-old.\n2. Identify one step where you hesitated or used jargon.\n3. Re-read your notes on that exact gap, then simplify again."
    }
}
