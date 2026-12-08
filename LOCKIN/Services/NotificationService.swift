import Foundation
import UserNotifications

@MainActor
final class NotificationService: ObservableObject {
    static let shared = NotificationService()

    @Published var isAuthorized: Bool = false

    private let center = UNUserNotificationCenter.current()
    private let focusCompletionID = "lockin.focus.completion"

    func refreshStatus() async {
        let settings = await center.notificationSettings()
        isAuthorized = settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional
    }

    func requestPermission() async {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            isAuthorized = granted
        } catch {
            isAuthorized = false
        }
    }

    func scheduleFocusCompletionNotification(objective: String, fireDate: Date) {
        let interval = fireDate.timeIntervalSinceNow
        guard interval > 2 else { return }

        let content = UNMutableNotificationContent()
        content.title = "Focus Session Complete"
        content.body = "You finished \"\(objective)\". Take a deliberate break and claim your Focus Credits."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
        let request = UNNotificationRequest(identifier: focusCompletionID, content: content, trigger: trigger)
        center.add(request)
    }

    func cancelFocusCompletionNotification() {
        center.removePendingNotificationRequests(withIdentifiers: [focusCompletionID])
    }

    func scheduleDeadlineReminder(title: String, dueDate: Date, id: UUID) {
        let reminderDate = dueDate.addingTimeInterval(-3600 * 4) // 4 hours prior
        guard reminderDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = "Upcoming Deadline"
        content.body = "\(title) is due in 4 hours. Commit to a 25-minute block now."
        content.sound = .default

        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminderDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: "lockin.deadline.\(id.uuidString)", content: content, trigger: trigger)
        center.add(request)
    }
}
