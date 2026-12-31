import SwiftUI
import Combine

@main
struct YaoShiApp: App {
    @StateObject private var store = MedicineStore()
    @Environment(\.scenePhase) private var phase
    private let ticks = Timer.publish(every: 1, tolerance: 0.15, on: .main, in: .common).autoconnect()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .tint(Style.blue)
                .environment(\.locale, Locale(identifier: "zh_CN"))
                .environment(\.calendar, Clock.local)
                .task { await store.refresh() }
                .onChange(of: phase) { value in
                    if value == .active { Task { await store.refresh() } }
                }
                .onReceive(ticks) { date in
                    if phase == .active { store.tick(date) }
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
                    Task { await store.refresh() }
                }
        }
    }
}

@MainActor
final class MedicineStore: ObservableObject {
    @Published private(set) var data = Journal()
    @Published private(set) var now = Date()
    @Published private(set) var busy = false
    @Published private(set) var access = "检查中"
    @Published private(set) var warning: String?
    @Published var error: String?
    private var locked = false
    private let reminders = Reminders()
    private let file: URL
    private(set) var preview = false
    var alarms: Bool { data.preferAlarms && Reminders.supportsAlarms }
    var mode: String { alarms ? "系统闹钟" : "本地通知" }
    var next: AlertSpec? { data.alerts(now).first { !$0.test } }
    func plan(_ id: UUID) -> Plan? { data.plans.first { $0.id == id } }

    init() {
        let root = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        file = root.appendingPathComponent("YaoShi.json")
        #if DEBUG && targetEnvironment(simulator)
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-demo") || args.contains("-uiTest") {
            preview = true
            if args.contains("-demo") { data = Sample.make(at: now) }
            access = "模拟测试"
            return
        }
        #endif
        guard FileManager.default.fileExists(atPath: file.path) else { return }
        do {
            data = try JSONDecoder().decode(Journal.self, from: Data(contentsOf: file))
        } catch {
            locked = true
            warning = "本机数据暂时无法读取，已暂停写入。请解锁后重新打开应用。"
        }
    }

    private func persist(_ value: Journal) throws {
        guard !locked else { throw Problem("无法读取原有记录，未覆盖数据。") }
        if !preview {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            let bytes = try JSONEncoder().encode(value)
            try bytes.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
        data = value
    }

    func tick(_ date: Date) {
        guard !busy && !locked else { return }
        let timedOut = data.test.map { $0.date <= date } ?? false
        let newMinute = Int(now.timeIntervalSince1970 / 60) != Int(date.timeIntervalSince1970 / 60)
        let delayDue = data.records.contains { ($0.snooze?.date ?? .distantFuture) <= date }
        if timedOut || newMinute || delayDue {
            var updated = data
            updated.collect(date)
            do {
                if updated.records != data.records || updated.test != data.test || updated.zone != data.zone {
                    try persist(updated)
                } else { data = updated }
            } catch { self.error = error.localizedDescription }
        }
        if timedOut || newMinute || delayDue || data.test != nil { now = date }
    }

    func refresh(request: Bool = false) async {
        guard !locked, !busy else { return }
        busy = true
        defer { busy = false }
        now = Date()
        do {
            var current = data
            current.collect(now)
            try persist(current)
            if preview { return }
            let specs = current.alerts(now)
            if request || !specs.isEmpty { try await reminders.authorize(alarms: alarms, ask: request) }
            try await reminders.apply(specs, alarms: alarms)
            warning = nil
        } catch {
            warning = error.localizedDescription
            if request { self.error = error.localizedDescription }
        }
        if !preview { access = await reminders.status(alarms: alarms) }
    }

    // Board edits stay local and never need alert permissions.
    @discardableResult
    func editBoard(_ change: (inout Journal) throws -> Void) -> Bool {
        guard !busy else { error = "正在更新提醒，请稍后再试。"; return false }
        do {
            var updated = data
            try change(&updated)
            try persist(updated)
            return true
        } catch { self.error = error.localizedDescription; return false }
    }

    func mark(_ id: UUID, position: Int, crossed: Bool) {
        editBoard { value in
            try value.changePlan(id) { $0.board?.mark(position, crossed: crossed) }
        }
    }

    @discardableResult
    func update(_ change: (inout Journal, Date) throws -> Void) async -> Bool {
        guard !locked, !busy else { error = "当前无法写入，请稍后再试。"; return false }
        busy = true
        defer { busy = false }
        let start = Date()
        var before = data
        before.collect(start)
        var applied = false
        do {
            var candidate = before
            try change(&candidate, start)
            let useAlarms = candidate.preferAlarms && Reminders.supportsAlarms
            let prior = before.alerts(start)
            let desired = candidate.alerts(start)
            let switched = useAlarms != alarms
            let hasNew = !Set(desired.map(\.id)).isSubset(of: Set(prior.map(\.id)))
            let scheduling = switched || desired != prior
            if scheduling && !preview {
                if hasNew || switched {
                    try await reminders.authorize(alarms: useAlarms, ask: true)
                }
                // Start a test countdown after the permission prompt has been dismissed.
                if candidate.test?.id != before.test?.id, candidate.test != nil {
                    candidate.test = Delay(date: Date().addingTimeInterval(10))
                }
                if let newDate = desired.first(where: { item in
                    !item.test && !prior.contains(where: { $0.id == item.id }) && item.next <= Date()
                }), newDate.weekdays.isEmpty {
                    throw Problem("提醒时间已过，请重新选择时间。")
                }
                applied = true
                try await reminders.apply(candidate.alerts(Date()), alarms: useAlarms)
            }
            try persist(candidate)
            now = Date()
            if scheduling {
                warning = nil
                if !preview { access = await reminders.status(alarms: useAlarms) }
            }
            return true
        } catch {
            self.error = error.localizedDescription
            if applied {
                do { try await reminders.apply(before.alerts(Date()), alarms: alarms) }
                catch { warning = "部分提醒未能恢复，请在响铃设置中重新检查。" }
            }
            if !preview { access = await reminders.status(alarms: alarms) }
            return false
        }
    }

    func trial() async {
        await update { value, date in
            value.test = value.test == nil ? Delay(date: date.addingTimeInterval(10)) : nil
        }
    }
}

#if DEBUG && targetEnvironment(simulator)
enum Sample {
    static func make(at now: Date) -> Journal {
        var result = Journal()
        let cal = Clock.local
        let start = cal.startOfDay(for: now)
        let m = Clock.minute(now)
        for (i, name) in ["药品 A", "药品 B", "药品 C"].enumerated() {
            var plan = Plan()
            plan.name = name
            plan.note = ["白色药盒", "蓝色药盒", ""][i]
            plan.since = start
            plan.slots = Array(Set([max(0, m - 180 + i * 60), min(1439, m + 35 + i * 55)])).sorted().map { Slot(minute: $0) }
            if i != 2 {
                plan.board = try? Board(i == 0 ? 10 : 20)
                for n in (i == 0 ? [0, 1, 3] : [0, 4]) { plan.board?.mark(n, crossed: true) }
            }
            result.plans.append(plan)
        }
        result.collect(now)
        if let first = result.records.indices.last { result.records[first].taken = now }
        return result
    }
}
#endif
