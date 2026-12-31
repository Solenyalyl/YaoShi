import SwiftUI

enum Style {
    static let blue = Color(red: 0.07, green: 0.36, blue: 0.85)
    static let ink = Color(red: 0.07, green: 0.16, blue: 0.27)
    static let muted = Color(red: 0.30, green: 0.39, blue: 0.51)
    static let pale = Color(red: 0.91, green: 0.95, blue: 1)
    static let surface = Color(red: 0.956, green: 0.969, blue: 0.988)
    static let mint = Color(red: 0.03, green: 0.44, blue: 0.34)
}

extension View {
    func card() -> some View {
        background(Color.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Style.muted.opacity(0.10)))
    }

    func reportErrors(_ store: MedicineStore) -> some View {
        alert("药时", isPresented: Binding(get: { store.error != nil }, set: { if !$0 { store.error = nil } })) {
            Button("知道了", role: .cancel) { store.error = nil }
        } message: { Text(store.error ?? "") }
    }
}

struct Primary: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.headline).frame(maxWidth: .infinity).frame(minHeight: 54)
            .foregroundStyle(.white)
            .background(Style.blue, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
            .opacity(configuration.isPressed ? 0.76 : 1)
    }
}

enum SectionTab: String, CaseIterable, Identifiable {
    case today = "今天", plans = "全部计划", stock = "剩余药量"
    var id: String { rawValue }
}

enum Panel: Identifiable {
    case settings, history, edit(Plan?), board(Plan?), dose(Dose)
    var id: String {
        switch self {
        case .settings: return "settings"
        case .history: return "history"
        case .edit(let p): return "edit-" + (p?.id.uuidString ?? "new")
        case .board(let p): return "board-" + (p?.id.uuidString ?? "new")
        case .dose(let d): return d.id
        }
    }
}

struct HomeView: View {
    @EnvironmentObject private var store: MedicineStore
    @State private var tab = SectionTab.today
    @State private var panel: Panel?

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                VStack(spacing: 16) {
                    if let warning = store.warning {
                        Button { panel = .settings } label: {
                            Label(warning, systemImage: "exclamationmark.circle")
                                .font(.subheadline).multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding().background(.orange.opacity(0.13), in: RoundedRectangle(cornerRadius: 16))
                        }.foregroundStyle(Color.brown)
                    }
                    if store.data.test != nil { TrialButton() }
                    if tab != .stock && !store.data.plans.isEmpty { hero }
                    tabs
                    switch tab {
                    case .today: today
                    case .plans: plans
                    case .stock: boards
                    }
                }
                .padding(.horizontal, 18).padding(.bottom, 24).frame(maxWidth: 650)
                .frame(maxWidth: .infinity)
            }.id(tab)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button { panel = tab == .stock ? .board(nil) : .edit(nil) } label: {
                Label(tab == .stock ? "添加药板" : "添加提醒", systemImage: "plus")
            }
            .accessibilityIdentifier(tab == .stock ? "addBoard" : "addReminder")
            .buttonStyle(Primary()).frame(maxWidth: 616)
            .padding(.horizontal, 18).padding(.vertical, 12)
            .frame(maxWidth: .infinity).background(.white).overlay(alignment: .top) { Divider() }
        }
        .background(Style.surface.ignoresSafeArea())
        .foregroundStyle(Style.ink)
        .preferredColorScheme(.light)
        .sheet(item: $panel) { route in
            NavigationStack {
                switch route {
                case .edit(let p): PlanEditor(plan: p)
                case .board(let p): BoardEditor(plan: p)
                case .history: HistoryView()
                case .settings: SettingsView()
                case .dose(let d): DoseView(dose: d)
                }
            }.presentationDragIndicator(.visible)
             .reportErrors(store)
        }
        .alert("药时", isPresented: Binding(
            get: { panel == nil && store.error != nil },
            set: { if !$0 { store.error = nil } }
        )) { Button("知道了", role: .cancel) { store.error = nil } }
        message: { Text(store.error ?? "") }
        .onAppear {
            #if DEBUG && targetEnvironment(simulator)
            let args = ProcessInfo.processInfo.arguments
            if args.contains("-stock") { tab = .stock }
            if args.contains("-editor") { panel = .edit(nil) }
            #endif
        }
    }

    private var header: some View {
        HStack(spacing: 16) {
            Text("药时").font(.system(size: 30, weight: .bold))
            Spacer()
            Button { panel = .history } label: {
                HStack(spacing: 5) { Image(systemName: "clock.arrow.circlepath"); Text("记录") }
                    .frame(minHeight: 44)
            }.accessibilityIdentifier("history")
            Button { panel = .settings } label: {
                Image(systemName: "gearshape").font(.title2).frame(width: 44, height: 44)
            }.accessibilityLabel("响铃设置").accessibilityIdentifier("settings")
        }.buttonStyle(.plain).padding(.leading, 20).padding(.trailing, 10)
            .padding(.vertical, 10).frame(maxWidth: 650)
    }

    private var tabs: some View {
        HStack(spacing: 16) {
            ForEach(SectionTab.allCases) { item in
                Button {
                    tab = item
                } label: {
                    Text(item.rawValue).font(.system(size: tab == item ? 18 : 16, weight: tab == item ? .bold : .regular))
                        .foregroundStyle(tab == item ? Style.ink : Style.muted)
                        .lineLimit(1).fixedSize().frame(minHeight: 44)
                        .overlay(alignment: .bottom) {
                            if tab == item { Capsule().fill(Style.blue).frame(width: 25, height: 4) }
                        }
                }.buttonStyle(.plain).accessibilityIdentifier("tab-" + item.rawValue)
                    .accessibilityAddTraits(tab == item ? .isSelected : [])
            }
            Spacer(minLength: 0)
            ViewThatFits(in: .horizontal) {
                Text(Clock.shortDay(store.now) + " 周" + Clock.weekName(Clock.local.component(.weekday, from: store.now))).fixedSize()
                Text(Clock.shortDay(store.now)).fixedSize()
                Color.clear.frame(width: 0)
            }.foregroundStyle(Style.muted).font(.caption)
        }
    }

    private var hero: some View {
        let next = store.next
        let warning = store.warning != nil
        return HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 7) {
                    Image(systemName: "bell")
                    Text("下一次提醒")
                    if let next, !warning {
                        Text(dayName(next.next)).font(.caption)
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(.white.opacity(0.18), in: Capsule())
                    }
                }.font(.subheadline).lineLimit(1).minimumScaleFactor(0.8)
                if let next, !warning {
                    Text(Clock.time(next.next))
                        .font(.system(size: 52, weight: .semibold, design: .rounded)).monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.72)
                    Text(next.name).lineLimit(1).font(.headline)
                } else {
                    Text(warning ? "请检查设置" : "暂无安排").font(.title2.bold()).padding(.top, 8)
                    Text(warning ? "提醒可能无法送达" : "没有启用的提醒").font(.subheadline)
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
            Image("CapsuleArt").resizable().scaledToFit().frame(maxWidth: 125).accessibilityHidden(true)
        }.padding(.leading, 21).padding(.trailing, 5).padding(.vertical, 15)
            .frame(minHeight: 152).foregroundStyle(.white)
            .background {
                ZStack {
                    LinearGradient(colors: [Style.blue, Color(red: 0.20, green: 0.54, blue: 1)], startPoint: .bottomLeading, endPoint: .topTrailing)
                    Circle().stroke(.white.opacity(0.075), lineWidth: 36).scaleEffect(1.4).offset(x: 110, y: -20)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 25, style: .continuous))
            .shadow(color: Style.blue.opacity(0.15), radius: 9, y: 5)
    }

    private func dayName(_ date: Date) -> String {
        if Clock.local.isDateInToday(date) { return "今天" }
        if Clock.local.isDateInTomorrow(date) { return "明天" }
        return Clock.shortDay(date)
    }

    private func empty(_ title: String, _ message: String) -> some View {
        VStack(spacing: 13) {
            Image("CapsuleArt").resizable().scaledToFit().padding(8).frame(width: 152, height: 152)
                .background(Circle().fill(Color(red: 0.80, green: 0.89, blue: 1)))
                .overlay(Circle().stroke(Style.pale, lineWidth: 10)).accessibilityHidden(true)
            Text(title).font(.title3.bold()).padding(.top, 13)
            Text(message).multilineTextAlignment(.center).font(.subheadline).lineSpacing(4).foregroundStyle(Style.muted)
            if tab != .stock && store.data.test == nil { TrialButton().padding(.top, 4) }
        }.padding(.top, 46).frame(maxWidth: .infinity)
    }

    @ViewBuilder private var today: some View {
        let rows = store.data.today(store.now)
        if rows.isEmpty {
            if store.data.plans.isEmpty { empty("还没有服药提醒", "添加药名和服药时间\n同一种药可以设置多个时间") }
            else { Text("今天没有其他服药安排").foregroundStyle(Style.muted).padding(.vertical, 56) }
        } else {
            VStack(spacing: 0) {
                ForEach(rows) { d in
                    if d.id != rows.first?.id { Divider() }
                    Button {
                        if d.scheduled <= Date() { panel = .dose(d) }
                        else if let p = store.plan(d.planID) { panel = .edit(p) }
                    } label: {
                        DoseRow(dose: d, left: store.plan(d.planID)?.board?.left, now: store.now)
                    }.buttonStyle(.plain).accessibilityIdentifier("dose-" + d.name)
                }
            }.padding(.horizontal, 15).card()
        }
    }

    @ViewBuilder private var plans: some View {
        if store.data.plans.isEmpty { empty("还没有提醒计划", "点击下方按钮添加第一项提醒") }
        else {
            VStack(spacing: 0) {
                ForEach(store.data.plans) { p in
                    if p.id != store.data.plans.first?.id { Divider() }
                    HStack {
                        Button { panel = .edit(p) } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(p.name).font(.headline)
                                Text(p.boardOnly ? "仅药板 · 设置提醒" : p.frequency + " · " + p.timeText)
                                    .font(.subheadline).foregroundStyle(Style.muted).multilineTextAlignment(.leading)
                            }.frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                        }.buttonStyle(.plain).accessibilityIdentifier("plan-" + p.name)
                        if p.boardOnly {
                            Image(systemName: "chevron.right").foregroundStyle(Style.muted)
                        } else {
                            Toggle("开启提醒", isOn: Binding(get: { p.enabled }, set: { enabled in
                                var next = p
                                next.enabled = enabled
                                Task { await store.update { try $0.save(next, at: $1) } }
                            })).labelsHidden().disabled(store.busy)
                        }
                    }.padding(.vertical, 18)
                }
            }.padding(.horizontal, 15).card()
        }
    }

    @ViewBuilder private var boards: some View {
        if store.data.plans.isEmpty { empty("添加第一块药板", "填写药名和现有颗数\n每颗都可以单独划掉或恢复") }
        else {
            HStack(spacing: 10) {
                Image(systemName: "pills").font(.title3)
                Text("点按或横划一颗药片，再点恢复。\n确认服药不会改变药量。")
                    .font(.subheadline).lineSpacing(3).frame(maxWidth: .infinity, alignment: .leading)
            }.foregroundStyle(Style.muted).padding(14)
                .background(Style.pale, in: RoundedRectangle(cornerRadius: 15))
            ForEach(store.data.plans) { plan in
                BoardCard(plan: plan) { panel = .board(plan) }
            }
        }
    }
}

struct TrialButton: View {
    @EnvironmentObject private var store: MedicineStore
    var body: some View {
        Button { Task { await store.trial() } } label: {
            if let test = store.data.test {
                Label("\(max(0, Int(ceil(test.date.timeIntervalSince(store.now))))) 秒后试响 · 取消", systemImage: "bell.slash")
            } else { Label("10 秒试响", systemImage: "bell") }
        }.font(.headline).foregroundStyle(Style.blue).frame(minHeight: 44)
            .disabled(store.busy).accessibilityIdentifier("trial")
    }
}
