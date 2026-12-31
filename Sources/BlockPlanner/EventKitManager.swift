import Foundation
import EventKit
import UserNotifications

struct CalendarItem: Identifiable, Equatable {
    var id: String
    var title: String
    var start: Date
    var end: Date
    var isAllDay: Bool
    var calendarName: String
}

struct ReminderItem: Identifiable, Equatable {
    var id: String
    var title: String
    var due: Date?
    var isCompleted: Bool
    var listName: String
    var notes: String
}

@MainActor
final class EventKitManager: ObservableObject {
    @Published var events: [CalendarItem] = []
    @Published var reminders: [ReminderItem] = []
    @Published var calendarGranted = false
    @Published var remindersGranted = false
    @Published var statusMessage = "Calendar and Reminders are not connected yet."

    private let store = EKEventStore()

    func requestAccess() {
        if #available(macOS 14.0, *) {
            store.requestFullAccessToEvents { [weak self] granted, _ in
                Task { @MainActor in
                    self?.calendarGranted = granted
                    self?.refresh()
                }
            }
            store.requestFullAccessToReminders { [weak self] granted, _ in
                Task { @MainActor in
                    self?.remindersGranted = granted
                    self?.refresh()
                }
            }
        } else {
            store.requestAccess(to: .event) { [weak self] granted, _ in
                Task { @MainActor in self?.calendarGranted = granted; self?.refresh() }
            }
            store.requestAccess(to: .reminder) { [weak self] granted, _ in
                Task { @MainActor in self?.remindersGranted = granted; self?.refresh() }
            }
        }
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }

    func refresh() {
        let calStatus = EKEventStore.authorizationStatus(for: .event)
        let remStatus = EKEventStore.authorizationStatus(for: .reminder)
        calendarGranted = calStatus == .fullAccess || calStatus == .authorized
        remindersGranted = remStatus == .fullAccess || remStatus == .authorized

        if calendarGranted {
            let cal = Calendar.current
            let start = cal.date(byAdding: .day, value: -42, to: Date()) ?? Date()
            let end = cal.date(byAdding: .day, value: 120, to: Date()) ?? Date()
            let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
            events = store.events(matching: predicate)
                .sorted { $0.startDate < $1.startDate }
                .map {
                    CalendarItem(
                        id: $0.eventIdentifier ?? UUID().uuidString,
                        title: $0.title ?? "Untitled quest",
                        start: $0.startDate,
                        end: $0.endDate,
                        isAllDay: $0.isAllDay,
                        calendarName: $0.calendar?.title ?? "Calendar"
                    )
                }
        } else {
            events = Self.sampleEvents()
        }

        if remindersGranted {
            let predicate = store.predicateForReminders(in: nil)
            store.fetchReminders(matching: predicate) { [weak self] found in
                Task { @MainActor in
                    guard let self else { return }
                    self.reminders = (found ?? [])
                        .map {
                            ReminderItem(
                                id: $0.calendarItemIdentifier,
                                title: $0.title ?? "Untitled task",
                                due: $0.dueDateComponents?.date,
                                isCompleted: $0.isCompleted,
                                listName: $0.calendar?.title ?? "Reminders",
                                notes: $0.notes ?? ""
                            )
                        }
                        .sorted { ($0.due ?? .distantFuture) < ($1.due ?? .distantFuture) }
                    self.scheduleNotifications()
                }
            }
        } else {
            reminders = Self.sampleReminders()
        }

        if calendarGranted && remindersGranted {
            statusMessage = "Synced with Apple Calendar and Reminders."
        } else if calendarGranted || remindersGranted {
            statusMessage = "Partly synced. Grant the other permission in System Settings for the full map."
        } else {
            statusMessage = "Showing sample quests. Connect Apple Calendar and Reminders to sync your real map."
        }
    }

    func addEvent(title: String, start: Date, end: Date) {
        guard calendarGranted, let calendar = store.defaultCalendarForNewEvents else { return }
        let event = EKEvent(eventStore: store)
        event.title = title
        event.startDate = start
        event.endDate = end
        event.calendar = calendar
        try? store.save(event, span: .thisEvent)
        refresh()
    }

    func addReminder(title: String, due: Date?) {
        guard remindersGranted, let calendar = store.defaultCalendarForNewReminders() else { return }
        let reminder = EKReminder(eventStore: store)
        reminder.title = title
        reminder.calendar = calendar
        if let due {
            reminder.dueDateComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: due)
            reminder.addAlarm(EKAlarm(absoluteDate: due))
        }
        try? store.save(reminder, commit: true)
        refresh()
    }

    func completeReminder(id: String) {
        guard remindersGranted,
              let item = store.calendarItem(withIdentifier: id) as? EKReminder else { return }
        item.isCompleted = true
        try? store.save(item, commit: true)
        refresh()
    }

    var nextToday: String {
        let cal = Calendar.current
        if let event = events.first(where: { cal.isDateInToday($0.start) && $0.end > Date() }) {
            return event.title
        }
        if let reminder = reminders.first(where: { !$0.isCompleted }) {
            return reminder.title
        }
        return "No quests left today"
    }

    private func scheduleNotifications() {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        let upcoming = reminders.filter { !$0.isCompleted && ($0.due ?? .distantPast) > Date() }.prefix(20)
        for reminder in upcoming {
            guard let due = reminder.due else { continue }
            let content = UNMutableNotificationContent()
            content.title = "Quest reminder"
            content.body = reminder.title
            content.sound = .default
            let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: due)
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            let request = UNNotificationRequest(identifier: "reminder." + reminder.id, content: content, trigger: trigger)
            center.add(request)
        }
    }

    private static func sampleEvents() -> [CalendarItem] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return [
            CalendarItem(id: "sample1", title: "Sample quest. Connect Calendar to replace this.", start: today.addingTimeInterval(9 * 3600), end: today.addingTimeInterval(10 * 3600), isAllDay: false, calendarName: "Sample"),
            CalendarItem(id: "sample2", title: "Family adventure", start: today.addingTimeInterval(18 * 3600), end: today.addingTimeInterval(19 * 3600), isAllDay: false, calendarName: "Sample")
        ]
    }

    private static func sampleReminders() -> [ReminderItem] {
        [
            ReminderItem(id: "s1", title: "Sample task. Connect Reminders to replace this.", due: Date().addingTimeInterval(3600), isCompleted: false, listName: "Sample", notes: ""),
            ReminderItem(id: "s2", title: "Water the crops", due: nil, isCompleted: false, listName: "Sample", notes: "")
        ]
    }
}
