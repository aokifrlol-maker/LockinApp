import Foundation

struct DailyStudyPoint: Identifiable {
    let id = UUID()
    let dayLabel: String
    let date: Date
    let studyMinutes: Int
    let workoutMinutes: Int
}

enum AnalyticsEngine {
    static func lastSevenDays(sessions: [FocusSession], workouts: [WorkoutLog]) -> [DailyStudyPoint] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"

        return (0..<7).reversed().map { offset in
            let day = cal.date(byAdding: .day, value: -offset, to: today) ?? today
            let studyMins = sessions
                .filter { cal.isDate($0.startedAt, inSameDayAs: day) }
                .reduce(0) { $0 + $1.completedSeconds } / 60
            let workoutMins = workouts
                .filter { cal.isDate($0.date, inSameDayAs: day) }
                .reduce(0) { $0 + $1.durationMinutes }
            return DailyStudyPoint(
                dayLabel: formatter.string(from: day),
                date: day,
                studyMinutes: studyMins,
                workoutMinutes: workoutMins
            )
        }
    }

    static func completionRate(sessions: [FocusSession]) -> Double {
        guard !sessions.isEmpty else { return 0 }
        let completed = sessions.filter { $0.status == "completed" }.count
        return Double(completed) / Double(sessions.count)
    }

    /// Evidence-based, non-medical correlation insight when enough logged days exist.
    static func sleepFocusCorrelation(entries: [LifestyleEntry], sessions: [FocusSession]) -> String? {
        guard entries.count >= 3 else { return nil }
        let cal = Calendar.current
        var wellRestedStudy: [Int] = []
        var shortSleepStudy: [Int] = []

        for entry in entries {
            let mins = sessions
                .filter { cal.isDate($0.startedAt, inSameDayAs: entry.date) }
                .reduce(0) { $0 + $1.completedSeconds } / 60
            if entry.sleepHours >= 7.5 {
                wellRestedStudy.append(mins)
            } else {
                shortSleepStudy.append(mins)
            }
        }

        guard !wellRestedStudy.isEmpty, !shortSleepStudy.isEmpty else { return nil }
        let avgGood = wellRestedStudy.reduce(0, +) / wellRestedStudy.count
        let avgShort = shortSleepStudy.reduce(0, +) / shortSleepStudy.count
        if avgGood > avgShort {
            return "On days you report sleeping 7.5+ hours, your completed study time averages \(avgGood) min vs \(avgShort) min on shorter-sleep days."
        }
        return "Keep logging sleep and study sessions to uncover your personal peak-focus patterns."
    }
}
