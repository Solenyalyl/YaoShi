import SwiftUI
import UserNotifications
#if canImport(AlarmKit)
import AlarmKit
import ActivityKit

@available(iOS 26.0, *)
private struct ReminderMetadata: AlarmMetadata {}
#endif

final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completion: @escaping (UNNotificationPresentationOptions) -> Void) {
        completion([.banner, .list, .sound])
    }
}

@MainActor
final class Reminders {
    private let center = UNUserNotificationCenter.current()
    private let delegate = NotificationDelegate()

    init() { center.delegate = delegate }

    static var supportsAlarms: Bool {
        #if canImport(AlarmKit)
        if #available(iOS 26, *) { return true }
        #endif
        return false
    }

    func status(alarms: Bool) async -> String {
        #if canImport(AlarmKit)
        if #available(iOS 26, *), alarms {
            switch AlarmManager.shared.authorizationState {
            case .authorized: return "已允许"
            case .denied: return "未允许"
            default: return "尚未请求"
            }
        }
        #endif
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized:
            return settings.soundSetting == .enabled ? "已允许" : "通知声音已关闭"
        case .notDetermined: return "尚未请求"
        default: return "未允许有声通知"
        }
    }

    func authorize(alarms: Bool, ask: Bool) async throws {
        #if canImport(AlarmKit)
        if #available(iOS 26, *), alarms {
            let manager = AlarmManager.shared
            if ask && manager.authorizationState == .notDetermined {
                _ = try await manager.requestAuthorization()
            }
            guard manager.authorizationState == .authorized else {
                throw Problem("请在系统设置中允许「药时」使用闹钟，或在响铃设置中选择本地通知。")
            }
            return
        }
        #endif
        var settings = await center.notificationSettings()
        if ask && settings.authorizationStatus == .notDetermined {
            _ = try await center.requestAuthorization(options: [.alert, .sound])
            settings = await center.notificationSettings()
        }
        guard settings.authorizationStatus == .authorized else {
            throw Problem("请在系统设置中允许「药时」发送通知。")
        }
    }

    func apply(_ specs: [AlertSpec], alarms: Bool) async throws {
        #if canImport(AlarmKit)
        if #available(iOS 26, *), alarms {
            try await setAlarms(specs)
            await removeNotifications()
            return
        }
        #endif
        try await setNotifications(specs)
        #if canImport(AlarmKit)
        if #available(iOS 26, *), AlarmManager.shared.authorizationState == .authorized {
            try await setAlarms([])
        }
        #endif
    }

    private func removeNotifications() async {
        let old = await center.pendingNotificationRequests()
        let ids = old.map(\.identifier).filter { $0.hasPrefix("yaoshi.") }
        if !ids.isEmpty { center.removePendingNotificationRequests(withIdentifiers: ids) }
    }

    private func setNotifications(_ specs: [AlertSpec]) async throws {
        let wanted = Set(specs.flatMap(\.notificationIDs))
        guard wanted.count <= 60 else { throw Problem("本地通知时段过多，请精简计划或重复日期。") }
        let old = await center.pendingNotificationRequests()
        let current = Set(old.map(\.identifier).filter { $0.hasPrefix("yaoshi.") })
        let obsolete = current.subtracting(wanted)
        if !obsolete.isEmpty { center.removePendingNotificationRequests(withIdentifiers: Array(obsolete)) }
        for spec in specs {
            let content = UNMutableNotificationContent()
            content.title = spec.test ? "药时试响" : "用药提醒"
            content.body = spec.test ? "本次试响不会生成记录。" : "请打开药时核对本次提醒。"
            content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: "bell.wav"))
            let days = spec.weekdays.sorted()
            for (index, id) in spec.notificationIDs.enumerated() where !current.contains(id) {
                let trigger: UNNotificationTrigger
                if days.isEmpty {
                    guard spec.next > Date() else { continue }
                    let interval = max(1, spec.next.timeIntervalSinceNow)
                    trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
                } else {
                    var components = DateComponents()
                    components.hour = spec.minute / 60
                    components.minute = spec.minute % 60
                    if days.count != 7 { components.weekday = days[index] }
                    trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
                }
                try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
            }
        }
        let actual = Set((await center.pendingNotificationRequests()).map(\.identifier))
        let expected = Set(specs.filter { $0.next.timeIntervalSinceNow > 1 || !$0.weekdays.isEmpty }.flatMap(\.notificationIDs))
        guard expected.isSubset(of: actual) else { throw Problem("系统没有接收全部提醒，请在响铃设置中重试。") }
    }

    #if canImport(AlarmKit)
    @available(iOS 26, *)
    private func setAlarms(_ specs: [AlertSpec]) async throws {
        let manager = AlarmManager.shared
        guard manager.authorizationState == .authorized else {
            if specs.isEmpty { return }
            throw Problem("尚未获得系统闹钟权限。")
        }
        let existing = try manager.alarms
        let ids = Set(specs.map(\.id))
        for alarm in existing where !ids.contains(alarm.id) {
            // Don't silence the just-fired one-time alarm as the app comes to the foreground.
            if case .alerting = alarm.state { continue }
            try manager.cancel(id: alarm.id)
        }
        let current = Set(existing.map(\.id))
        let weekdays: [Locale.Weekday] = [.sunday, .monday, .tuesday, .wednesday, .thursday, .friday, .saturday]
        for spec in specs where !current.contains(spec.id) {
            let schedule: Alarm.Schedule
            if spec.weekdays.isEmpty {
                guard spec.next > Date() else { continue }
                schedule = .fixed(spec.next)
            } else {
                let time = Alarm.Schedule.Relative.Time(hour: spec.minute / 60, minute: spec.minute % 60)
                let days = spec.weekdays.sorted().map { weekdays[$0 - 1] }
                schedule = .relative(.init(time: time, repeats: .weekly(days)))
            }
            let title: LocalizedStringResource = spec.test ? "药时试响" : "用药提醒"
            let stop = AlarmButton(text: "停止", textColor: .white, systemImageName: "stop.fill")
            let alert = AlarmPresentation.Alert(title: title, stopButton: stop)
            let attrs = AlarmAttributes(presentation: AlarmPresentation(alert: alert),
                                        metadata: ReminderMetadata(), tintColor: Color.blue)
            let config = AlarmManager.AlarmConfiguration<ReminderMetadata>.alarm(schedule: schedule, attributes: attrs)
            _ = try await manager.schedule(id: spec.id, configuration: config)
        }
    }
    #endif
}
