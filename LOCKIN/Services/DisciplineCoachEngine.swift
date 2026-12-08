import Foundation

enum DisciplineCoachEngine {
    struct ContextSnapshot {
        let userName: String
        let personality: CoachPersonality
        let todayStudyMinutes: Int
        let studyGoalMinutes: Int
        let todayWorkoutMinutes: Int
        let pendingAssignments: [AssignmentItem]
        let upcomingExams: [ExamItem]
        let reclaimedMinutesToday: Int
        let lowEnergyMode: Bool
    }

    static func generateReply(to userInput: String, context: ContextSnapshot) -> String {
        let lower = userInput.lowercased()

        if lower.contains("procrastinat") || lower.contains("stuck") || lower.contains("can't start") || lower.contains("cant start") {
            let nextTask = context.pendingAssignments.first?.title ?? "your highest-priority task"
            return style(
                base: "You're struggling to get started. Forget finishing \(nextTask) right now — commit to just 5 minutes on the first tiny step. Once you cross 5 minutes, momentum takes over.",
                personality: context.personality
            )
        }

        if lower.contains("exam") || lower.contains("test") || lower.contains("midterm") || lower.contains("final") {
            if let exam = context.upcomingExams.first {
                let days = max(0, Calendar.current.dateComponents([.day], from: Date(), to: exam.examDate).day ?? 0)
                return style(
                    base: "You have \(exam.title) (\(exam.courseCode)) in \(days) days. Run a 45-minute Active Recall session today and review weak flashcards instead of passive re-reading.",
                    personality: context.personality
                )
            }
            return style(
                base: "Add your upcoming exam dates in Academics so LOCKIN can automatically activate Exam Mode and build a spaced-repetition revision schedule.",
                personality: context.personality
            )
        }

        if lower.contains("tired") || lower.contains("exhaust") || lower.contains("burnout") || context.lowEnergyMode {
            return style(
                base: "Protect your recovery. Switch to a single 15-minute review block, drink water, and prioritize 8 hours of sleep tonight. Sustainable consistency beats one heroic all-nighter.",
                personality: context.personality
            )
        }

        if lower.contains("workout") || lower.contains("exercise") || lower.contains("gym") {
            return style(
                base: "You've logged \(context.todayWorkoutMinutes) min of movement today. Even a 15-minute bodyweight circuit (squats, push-ups, plank) boosts focus for the next 2 hours.",
                personality: context.personality
            )
        }

        if lower.contains("review") || lower.contains("progress") || lower.contains("how am i") {
            let remaining = max(0, context.studyGoalMinutes - context.todayStudyMinutes)
            return style(
                base: "Today's check-in: \(context.todayStudyMinutes)/\(context.studyGoalMinutes) study min logged, \(context.todayWorkoutMinutes) movement min, and ~\(context.reclaimedMinutesToday) min reclaimed from distractions. \(remaining > 0 ? "One \(min(remaining, 45))-minute Focus block closes the gap." : "Mind target hit — protect your evening wind-down.")",
                personality: context.personality
            )
        }

        // Default actionable next-step guidance
        if let top = context.pendingAssignments.first {
            return style(
                base: "Your highest-leverage move right now is \"\(top.title)\" (\(top.courseCode)). Start a 25-minute Focus session and put distracting apps behind your shield until the timer finishes.",
                personality: context.personality
            )
        }

        return style(
            base: "You have \(context.todayStudyMinutes) of \(context.studyGoalMinutes) study minutes completed today. Pick one concrete outcome for the next 25 minutes and lock in.",
            personality: context.personality
        )
    }

    private static func style(base: String, personality: CoachPersonality) -> String {
        switch personality {
        case .supportive:
            return "You've got this. \(base)"
        case .professional:
            return "Recommendation: \(base)"
        case .direct:
            return base
        case .strict:
            return "Stay locked in. \(base) No excuses — execute the next block."
        case .minimalist:
            return base.components(separatedBy: ". ").prefix(2).joined(separator: ". ") + "."
        case .drillInstructor:
            return "Eyes on the mission! \(base) Drop the phone and move!"
        }
    }
}
