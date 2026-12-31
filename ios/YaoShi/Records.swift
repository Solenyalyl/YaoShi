import SwiftUI

struct DoseRow: View {
    let dose: Dose
    let left: Int?
    let now: Date

    var body: some View {
        HStack(spacing: 11) {
            Text(Clock.hm(dose.minute)).font(.system(size: 20, weight: .semibold, design: .rounded))
                .monospacedDigit().foregroundStyle(dose.taken == nil ? Style.ink : Style.muted)
            VStack(alignment: .leading, spacing: 5) {
                Text(dose.name).font(.headline).lineLimit(2)
                if let t = dose.taken {
                    Text("记录于 " + Clock.time(t)).font(.caption).foregroundStyle(Style.muted)
                } else if let t = dose.snooze {
                    Text(Clock.time(t.date) + " 再提醒").font(.caption).foregroundStyle(Style.muted)
                } else if !dose.note.isEmpty {
                    Text(dose.note).font(.caption).foregroundStyle(Style.muted).lineLimit(2)
                }
                if let left {
                    Text("余 \(left) 颗").font(.caption).foregroundStyle(left == 0 ? .orange : Style.blue)
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
            if dose.taken != nil {
                Label("已服", systemImage: "checkmark").font(.subheadline.bold())
                    .foregroundStyle(Style.mint).padding(9).background(Style.mint.opacity(0.10), in: Capsule())
            } else if dose.snooze != nil {
                Text("已推迟").font(.subheadline).foregroundStyle(Style.blue)
            } else if dose.scheduled <= now {
                Text("待确认").font(.subheadline.bold()).foregroundStyle(Style.blue)
                    .padding(9).background(Style.pale, in: Capsule())
            } else {
                Text("未到时").font(.subheadline).foregroundStyle(Style.muted)
            }
        }.padding(.vertical, 16).contentShape(Rectangle())
    }
}

struct HistoryView: View {
    @EnvironmentObject private var store: MedicineStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            if store.data.records.isEmpty {
                Text("暂无记录，到达提醒时间后会显示在这里。").foregroundStyle(.secondary)
            } else {
                Section {
                    ForEach(Array(store.data.records.prefix(200))) { dose in
                        NavigationLink {
                            DoseView(dose: dose)
                        } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(dose.day).font(.caption).foregroundStyle(.secondary)
                                HStack {
                                    Text(Clock.hm(dose.minute)).monospacedDigit()
                                    Text(dose.name).fontWeight(.semibold)
                                    Spacer()
                                    Text(dose.taken != nil ? "已服" : "未确认").font(.subheadline)
                                        .foregroundStyle(dose.taken == nil ? Style.muted : Style.mint)
                                }
                            }.padding(.vertical, 4)
                        }
                    }
                } header: { Text("最近 200 项 · 按计划时间排列") }
                footer: { Text("未确认表示没有服药记录。") }
            }
        }.navigationTitle("服药记录").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) {
                Button("完成") { dismiss() }.accessibilityIdentifier("closeHistory")
            } }
    }
}

struct DoseView: View {
    @EnvironmentObject private var store: MedicineStore
    @Environment(\.dismiss) private var dismiss
    let dose: Dose
    @State private var askUndo = false
    private var current: Dose { store.data.records.first { $0.id == dose.id } ?? dose }

    var body: some View {
        let d = current
        return Form {
            Section {
                Text(d.name).font(.title2.bold())
                if !d.note.isEmpty { Text(d.note) }
                LabeledContent("提醒时间", value: d.day + " " + Clock.hm(d.minute))
                if let taken = d.taken {
                    LabeledContent("记录时间", value: Clock.key(taken) + " " + Clock.time(taken))
                }
            } footer: {
                Text("请在实际服药后确认。记录时间和药板独立，药片需要手动划掉。")
            }
            if d.taken != nil {
                Button("撤销这条记录", role: .destructive) { askUndo = true }.accessibilityIdentifier("undo")
            } else {
                Section {
                    Button("我已服用，记录时间") { act(.confirm) }
                        .buttonStyle(Primary()).accessibilityIdentifier("confirmDose").listRowInsets(EdgeInsets())
                }
                if let delay = d.snooze {
                    Button("取消 " + Clock.time(delay.date) + " 的再次提醒") { act(.cancel) }
                } else if d.day == Clock.key(Date()), store.plan(d.planID)?.enabled == true {
                    Button("10 分钟后再提醒") { act(.snooze) }.accessibilityIdentifier("later")
                }
            }
        }.disabled(store.busy).navigationTitle(d.taken == nil ? "核对服药" : "已记录服药")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("关闭") { dismiss() } } }
            .confirmationDialog("撤销本次服药记录？药板将保持不变。", isPresented: $askUndo, titleVisibility: .visible) {
                Button("确认撤销", role: .destructive) { act(.undo) }
            }
    }

    private func act(_ action: Journal.Action) {
        Task {
            if await store.update({ try $0.act(action, on: dose.id, at: $1) }) { dismiss() }
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject private var store: MedicineStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        Form {
            Section {
                if Reminders.supportsAlarms {
                    Picker("提醒方式", selection: Binding(get: { store.alarms }, set: { enabled in
                        Task { await store.update { state, _ in state.preferAlarms = enabled } }
                    })) {
                        Text("系统闹钟").tag(true)
                        Text("本地通知").tag(false)
                    }.pickerStyle(.segmented)
                } else { LabeledContent("提醒方式", value: "本地通知") }
                LabeledContent(store.mode + "权限", value: store.access)
                Button("重新检查并授权") { Task { await store.refresh(request: true) } }
                Button("打开系统设置") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            } header: { Text("提醒方式") }
            footer: {
                Text(store.alarms ? "使用 iPhone 的系统闹钟。停止响铃后，打开药时核对本次提醒。" :
                    "通知声音受静音模式、专注模式和系统设置影响。请检查声音和锁屏通知。")
            }
            if let warning = store.warning { Text(warning).foregroundStyle(.orange) }
            Section {
                TrialButton()
            } footer: { Text("点按后锁屏等待。试响不会生成服药记录或改变药量。") }
            Section("数据与隐私") {
                Text("提醒和服药记录保存在本机。锁屏提醒不显示药名和备注。卸载应用会删除本机数据。")
            }
        }
        .disabled(store.busy)
        .navigationTitle("响铃设置").navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .confirmationAction) {
            Button("完成") { dismiss() }.accessibilityIdentifier("closeSettings")
        } }
    }
}
