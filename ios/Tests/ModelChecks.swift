import Foundation

@main
struct Checks {
    static func main() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        let base = Clock.day("2026-12-28", cal)!
        func at(_ m: Int) -> Date { Clock.at(base, m, cal)! }
        var count = 0
        func check(_ good: Bool, _ detail: String = #function, line: Int = #line) {
            precondition(good, "Check \(line): \(detail)")
            count += 1
        }
        var book = Journal()
        var p = Plan()
        p.name = "示例"
        p.slots = [Slot(minute: 1200), Slot(minute: 480)]
        p.board = try Board(12)
        try book.save(p, at: at(420), calendar: cal)
        let recurring = book.alerts(at(430), cal)
        check(recurring.count == 2 && recurring.first?.next == at(480))
        check(recurring.flatMap(\.notificationIDs).count == 2)
        book.collect(at(480), cal)
        book.collect(at(481), cal)
        check(book.records.count == 1)
        check(book.today(at(481), cal).count == 2)
        let key = book.records[0].id
        try book.act(.snooze, on: key, at: at(481))
        check(book.alerts(at(481), cal).first?.next == at(491))
        try book.act(.confirm, on: key, at: at(482))
        check(book.plans[0].board?.left == 12 && book.records[0].snooze == nil)
        do { try book.act(.confirm, on: key, at: at(483)); check(false) } catch { check(true) }
        try book.changePlan(p.id) { $0.board?.mark(10, crossed: true) }
        try book.changePlan(p.id) { $0.board?.mark(10, crossed: true) }
        try book.act(.undo, on: key, at: at(483))
        check(book.records[0].taken == nil && book.plans[0].board?.left == 11)
        try book.changePlan(p.id) { try $0.board?.add(10) }
        check(book.plans[0].board?.crossed == [10] && book.plans[0].board?.left == 21)
        let roundTrip = try JSONDecoder().decode(Journal.self, from: JSONEncoder().encode(book))
        check(book == roundTrip)
        try book.changePlan(p.id) { $0.board?.mark(10, crossed: false) }
        check(book.plans.first?.board?.left == 22)
        book.test = Delay(date: at(485))
        book.collect(at(486), cal)
        check(book.test == nil && book.records.count == 1)
        var other = p
        other.id = UUID()
        do { try book.save(other, at: at(490), calendar: cal); check(false) } catch { check(true) }
        other.name = "单次"
        other.oneDay = "2026-12-28"
        do { try book.save(other, at: at(490), calendar: cal); check(false) } catch { check(true) }
        other.slots = [Slot(minute: 510)]
        try book.save(other, at: at(490), calendar: cal)
        check(book.alerts(at(490), cal).first?.next == at(510))
        book.collect(at(510), cal)
        check(book.records.count == 2 && book.alerts(at(511), cal).count == 2)
        book.delete(other.id)
        check(book.records.count == 2)
        for bits in 1..<128 {
            var weekly = Plan()
            weekly.name = "每周"
            weekly.weekdays = Set((1...7).filter { bits & (1 << ($0-1)) != 0 })
            weekly.slots = [Slot(minute: 480)]
            var w = Journal()
            try w.save(weekly, at: at(490), calendar: cal)
            let a = w.alerts(at(491), cal)[0]
            check(a.next > at(491) && a.next <= at(480).addingTimeInterval(7*86400))
            check(weekly.weekdays.contains(cal.component(.weekday, from: a.next)))
            check(a.notificationIDs.count == (bits == 127 ? 1 : weekly.weekdays.count))
            w.collect(at(490).addingTimeInterval(7*86400), cal)
            check(w.records.count == weekly.weekdays.count)
        }
        var b = try Board(9999)
        for n in 0..<9999 { b.mark(n, crossed: true); check(b.left == 9998 - n) }
        b.mark(-1, crossed: false); b.mark(9999, crossed: false)
        check(b.left == 0)
        do { try b.add(1); check(false) } catch { check(true) }
        var boardOnly = Plan()
        boardOnly.name = "只有药板"
        boardOnly.board = b
        try book.save(boardOnly, at: at(520), calendar: cal)
        check(book.alerts(at(521), cal).count == 2 && !book.plans.last!.enabled)
        let unchanged = book.records
        book.delete(p.id)
        check(book.alerts(at(522), cal).isEmpty && book.records == unchanged)
        print("YaoShi: \(count) scheduling, record and board checks passed.")
    }
}
