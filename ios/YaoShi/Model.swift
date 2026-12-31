import Foundation

struct Problem: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

struct Board: Codable, Equatable {
    private(set) var total: Int
    private(set) var crossed: Set<Int> = []
    var left: Int { total - crossed.count }

    init(_ count: Int) throws {
        guard (1...9999).contains(count) else { throw Problem("请输入 1 至 9999 之间的颗数。") }
        total = count
    }

    mutating func add(_ count: Int) throws {
        guard count > 0, count <= 9999 - total else { throw Problem("补充后不能超过 9999 颗。") }
        total += count
    }

    mutating func mark(_ position: Int, crossed value: Bool) {
        guard (0..<total).contains(position) else { return }
        if value { crossed.insert(position) } else { crossed.remove(position) }
    }
}

struct Slot: Codable, Equatable, Identifiable {
    var id = UUID()
    var minute: Int
}

struct Plan: Identifiable, Codable, Equatable {
    var id = UUID()
    var name = ""
    var note = ""
    var slots: [Slot] = []
    // Gregorian weekdays, Sunday = 1. A single local date takes precedence.
    var weekdays = Set(1...7)
    var oneDay: String?
    var enabled = true
    var since = Date()
    var board: Board?
    var boardOnly: Bool { slots.isEmpty }
    var timeText: String { slots.map { Clock.hm($0.minute) }.joined(separator: "、") }
    var frequency: String {
        if let day = oneDay { return day }
        if weekdays.count == 7 { return "每天" }
        return "每周" + Clock.week.filter { weekdays.contains($0) }.map(Clock.weekName).joined(separator: "、")
    }

    func includes(_ day: Date, _ cal: Calendar) -> Bool {
        if let only = oneDay { return Clock.key(day, cal) == only }
        return weekdays.contains(cal.component(.weekday, from: day))
    }

    func next(_ minute: Int, after now: Date, _ cal: Calendar) -> Date? {
        guard enabled else { return nil }
        if let day = oneDay {
            guard let date = Clock.day(day, cal), let t = Clock.at(date, minute, cal),
                  t > now, t >= since else { return nil }
            return t
        }
        let start = cal.startOfDay(for: max(now, since))
        for offset in 0...7 {
            guard let day = cal.date(byAdding: .day, value: offset, to: start), includes(day, cal),
                  let t = Clock.at(day, minute, cal), t > now, t >= since else { continue }
            return t
        }
        return nil
    }

    func overlaps(_ other: Plan, _ cal: Calendar) -> Bool {
        guard other.id != id, enabled, other.enabled, name.caseInsensitiveCompare(other.name) == .orderedSame,
              !Set(slots.map(\.minute)).isDisjoint(with: other.slots.map(\.minute)) else { return false }
        if let day = oneDay.flatMap({ Clock.day($0, cal) }) { return other.includes(day, cal) }
        if let day = other.oneDay.flatMap({ Clock.day($0, cal) }) { return includes(day, cal) }
        return !weekdays.isDisjoint(with: other.weekdays)
    }
}

enum Clock {
    static var local: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }
    static let week = [2, 3, 4, 5, 6, 7, 1]
    static func weekName(_ day: Int) -> String { ["日","一","二","三","四","五","六"][day - 1] }
    static func hm(_ minute: Int) -> String { String(format: "%02d:%02d", minute / 60, minute % 60) }
    static func minute(_ date: Date, _ cal: Calendar = local) -> Int {
        cal.component(.hour, from: date) * 60 + cal.component(.minute, from: date)
    }
    static func time(_ date: Date) -> String { hm(minute(date)) }
    static func key(_ date: Date, _ cal: Calendar = local) -> String {
        let d = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", d.year!, d.month!, d.day!)
    }
    static func day(_ key: String, _ cal: Calendar = local) -> Date? {
        let p = key.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3, let d = cal.date(from: DateComponents(year: p[0], month: p[1], day: p[2])),
              Self.key(d, cal) == key else { return nil }
        return d
    }
    static func at(_ day: Date, _ minute: Int, _ cal: Calendar = local) -> Date? {
        guard (0..<1440).contains(minute),
              let t = cal.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: day),
              cal.isDate(t, inSameDayAs: day) else { return nil }
        return t
    }
    static func shortDay(_ date: Date) -> String {
        let cal = local
        return "\(cal.component(.month, from: date))月\(cal.component(.day, from: date))日"
    }
}

struct Dose: Identifiable, Codable, Equatable {
    let planID: UUID
    let name: String
    let note: String
    let day: String
    let minute: Int
    let scheduled: Date
    var taken: Date?
    var snooze: Delay?
    var id: String { "\(planID.uuidString):\(day):\(minute)" }
}

struct Delay: Equatable, Codable {
    var id = UUID()
    let date: Date
}

struct AlertSpec: Equatable, Identifiable {
    let id: UUID
    let next: Date
    let weekdays: Set<Int> // Empty for a single occurrence.
    let minute: Int
    let name: String
    var test = false
    var root: String { "yaoshi." + id.uuidString }
    var notificationIDs: [String] {
        if weekdays.isEmpty || weekdays.count == 7 { return [root] }
        return weekdays.sorted().map { root + "." + String($0) }
    }
}

struct Journal: Codable, Equatable {
    var plans: [Plan] = []
    var records: [Dose] = []
    var test: Delay?
    var preferAlarms = true
    var lastScan: Date?
    var zone = ""

    func occurrences(on day: Date, calendar cal: Calendar = Clock.local) -> [Dose] {
        let key = Clock.key(day, cal)
        return plans.filter { $0.enabled && $0.includes(day, cal) }.flatMap { p in
            p.slots.compactMap { slot -> Dose? in
                guard let t = Clock.at(day, slot.minute, cal), t >= p.since else { return nil }
                return Dose(planID: p.id, name: p.name, note: p.note, day: key, minute: slot.minute, scheduled: t)
            }
        }
    }

    // Compute missed occurrences without assuming that the person took a dose.
    mutating func collect(_ now: Date, _ cal: Calendar = Clock.local) {
        if let test, test.date <= now { self.test = nil }
        for i in records.indices {
            if let delay = records[i].snooze, delay.date <= now { records[i].snooze = nil }
        }
        let today = cal.startOfDay(for: now)
        let lowerBound = cal.date(byAdding: .day, value: -29, to: today) ?? today
        let moved = !zone.isEmpty && zone != cal.timeZone.identifier
        let start = max(lowerBound, min(lastScan ?? lowerBound, now))
        var day = cal.startOfDay(for: moved ? now : start)
        var ids = Set(records.map(\.id))
        while day <= today {
            for dose in occurrences(on: day, calendar: cal) where dose.scheduled <= now {
                if moved || dose.scheduled < start || !ids.insert(dose.id).inserted { continue }
                records.append(dose)
            }
            guard let next = cal.date(byAdding: .day, value: 1, to: day), next > day else { break }
            day = next
        }
        zone = cal.timeZone.identifier
        lastScan = now
        records.sort { $0.scheduled > $1.scheduled }
        if records.count > 1000 {
            records = Array(records.prefix(1000)) + records.dropFirst(1000).filter { $0.snooze != nil }
        }
    }

    func today(_ now: Date, _ cal: Calendar = Clock.local) -> [Dose] {
        let key = Clock.key(now, cal)
        var rows = records.filter { $0.day == key || $0.snooze != nil }
        let known = Set(rows.map(\.id))
        rows += occurrences(on: now, calendar: cal).filter { $0.scheduled > now && !known.contains($0.id) }
        return rows.sorted { $0.scheduled < $1.scheduled }
    }

    func alerts(_ now: Date, _ cal: Calendar = Clock.local) -> [AlertSpec] {
        var result: [AlertSpec] = []
        for p in plans where p.enabled {
            for slot in p.slots {
                guard let next = p.next(slot.minute, after: now, cal) else { continue }
                result.append(AlertSpec(id: slot.id, next: next, weekdays: p.oneDay == nil ? p.weekdays : [],
                                        minute: slot.minute, name: p.name))
            }
        }
        for d in records where d.taken == nil {
            if let later = d.snooze, later.date > now {
                result.append(AlertSpec(id: later.id, next: later.date, weekdays: [],
                                        minute: Clock.minute(later.date, cal), name: d.name))
            }
        }
        if let test, test.date > now {
            result.append(AlertSpec(id: test.id, next: test.date, weekdays: [],
                                    minute: Clock.minute(test.date, cal), name: "试响", test: true))
        }
        return result.sorted { $0.next < $1.next }
    }

    mutating func changePlan(_ id: UUID, _ edit: (inout Plan) throws -> Void) throws {
        guard let i = plans.firstIndex(where: { $0.id == id }) else { throw Problem("计划已更新，请重新选择。") }
        try edit(&plans[i])
    }

    mutating func save(_ input: Plan, at now: Date, calendar cal: Calendar = Clock.local) throws {
        var p = input
        p.name = p.name.trimmingCharacters(in: .whitespacesAndNewlines)
        p.note = p.note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !p.name.isEmpty, p.name.count <= 60, p.note.count <= 120 else { throw Problem("请检查药名和备注的长度。") }
        let old = plans.first { $0.id == p.id }
        if let board = old?.board { p.board = board }
        if p.boardOnly {
            guard p.board != nil else { throw Problem("请至少选择一个提醒时间。") }
            if plans.contains(where: { $0.id != p.id && $0.name.caseInsensitiveCompare(p.name) == .orderedSame }) {
                throw Problem("已有同名药品，请直接调整它的药板。")
            }
            p.enabled = false
        } else {
            let minutes = Set(p.slots.map(\.minute))
            guard minutes.count == p.slots.count, minutes.allSatisfy({ (0..<1440).contains($0) }) else {
                throw Problem("请检查重复或无效的时间。")
            }
            if let day = p.oneDay, Clock.day(day, cal) == nil {
                throw Problem("请选择有效的日期。")
            }
            guard p.oneDay != nil || (!p.weekdays.isEmpty && p.weekdays.isSubset(of: Set(1...7))) else {
                throw Problem("请至少选择一个星期。")
            }
            if p.enabled, let key = p.oneDay, let day = Clock.day(key, cal) {
                for m in minutes where (Clock.at(day, m, cal) ?? now) <= now {
                    let prior = records.contains { $0.planID == p.id && $0.day == key && $0.minute == m }
                    if !prior { throw Problem("请选择未来的时间。") }
                }
                guard minutes.contains(where: { (Clock.at(day, $0, cal) ?? now) > now }) else {
                    throw Problem("这一天的提醒时间已过。")
                }
            }
            guard !plans.contains(where: { p.overlaps($0, cal) }) else { throw Problem("此药在同一时间已有提醒。") }
        }
        // Changed rules get new system identifiers, so stale requests cannot be mistaken for new ones.
        let unchanged = old?.weekdays == p.weekdays && old?.oneDay == p.oneDay
        p.slots = p.slots.sorted { $0.minute < $1.minute }.map { slot in
            if unchanged, let match = old?.slots.first(where: { $0.minute == slot.minute }) { return match }
            return Slot(minute: slot.minute)
        }
        p.since = now
        cancelDelays(for: p.id)
        if let i = plans.firstIndex(where: { $0.id == p.id }) { plans[i] = p }
        else { plans.append(p) }
    }

    mutating func cancelDelays(for id: UUID) {
        for i in records.indices where records[i].planID == id { records[i].snooze = nil }
    }
    mutating func delete(_ id: UUID) {
        cancelDelays(for: id)
        plans.removeAll { $0.id == id }
    }
    enum Action { case confirm, undo, snooze, cancel }
    mutating func act(_ action: Action, on id: String, at now: Date) throws {
        guard let i = records.firstIndex(where: { $0.id == id }), records[i].scheduled <= now else {
            throw Problem("这条提醒还未到时间。")
        }
        switch action {
        case .confirm:
            guard records[i].taken == nil else { throw Problem("这次服药已经确认过了。") }
            records[i].taken = now
            records[i].snooze = nil
        case .undo:
            records[i].taken = nil
        case .snooze:
            guard records[i].taken == nil, plans.contains(where: { $0.id == records[i].planID && $0.enabled }) else {
                throw Problem("请先核对计划和服药记录。")
            }
            records[i].snooze = Delay(date: now.addingTimeInterval(600))
        case .cancel:
            records[i].snooze = nil
        }
    }
}
