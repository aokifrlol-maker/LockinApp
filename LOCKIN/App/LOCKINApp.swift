import SwiftUI
import SwiftData

@main
struct LOCKINApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .modelContainer(for: [
            UserProfile.self,
            FocusSession.self,
            BlockingRule.self,
            Course.self,
            AssignmentItem.self,
            ExamItem.self,
            FlashcardItem.self,
            ScheduleBlock.self,
            WorkoutLog.self,
            LifestyleEntry.self,
            CreditTransaction.self,
            InterventionLog.self,
            CoachMessage.self
        ])
    }
}
