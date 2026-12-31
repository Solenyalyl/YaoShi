import SwiftUI

struct PlanEditor: View {
    @EnvironmentObject private var store: MedicineStore
    @Environment(\.dismiss) private var dismiss
    let original: Plan?
    @State private var draft: Plan
    @State private var quantity = ""
    @State private var repeatMode: Int
    @State private var date: Date
    @State private var selection: Date = Date()
    @State private var editingID: UUID?
    @State private var pickTime = false
    @State private var confirmDelete = false

    init(plan: Plan?) {
        original = plan
        var value = plan ?? Plan()
        if value.boardOnly { value.enabled = true }
        _draft = State(initialValue: value)
        _repeatMode = State(initialValue: value.oneDay != nil ? 2 : (value.weekdays.count == 7 ? 0 : 1))
        let initial = value.oneDay.flatMap { Clock.day($0) } ?? Date()
        _date = State(initialValue: max(initial, Clock.local.startOfDay(for: Date())))
    }

    var body: some View {
        Form {
            Section("药品") {
                TextField("输入药品名称", text: $draft.name).accessibilityIdentifier("medicine")
                TextField("用量或备注（选填）", text: $draft.note).accessibilityIdentifier("note")
                if let board = draft.board {
                    LabeledContent("药板剩余", value: "\(board.left) 颗")
                } else {
                    QuantityField(value: $quantity, label: "现有药片（选填）")
                }
            }
            Section {
                ForEach(draft.slots) { slot in
                    HStack {
                        Button { choose(slot) } label: {
                            Text(Clock.hm(slot.minute)).font(.title2.monospacedDigit().bold())
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }.buttonStyle(.borderless)
                        Button(role: .destructive) { draft.slots.removeAll { $0.id == slot.id } } label: {
                            Image(systemName: "minus.circle").frame(width: 42, height: 38)
                        }.buttonStyle(.borderless).accessibilityLabel("移除此时间")
                    }
                }
                Button { choose(nil) } label: {
                    Label(draft.slots.isEmpty ? "选择时间" : "再加时间", systemImage: "plus.circle")
                }.accessibilityIdentifier("chooseTime")
            } header: { Text("提醒时间") }
            Section {
                Picker("重复", selection: $repeatMode) {
                    Text("每天").tag(0)
                    Text("指定星期").tag(1)
                    Text("仅一天").tag(2)
                }.pickerStyle(.segmented)
                if repeatMode == 1 {
                    HStack(spacing: 3) {
                        ForEach(Clock.week, id: \.self) { day in
                            Button {
                                if !draft.weekdays.insert(day).inserted { draft.weekdays.remove(day) }
                            } label: {
                                Text(Clock.weekName(day)).font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity, minHeight: 40)
                                    .foregroundStyle(draft.weekdays.contains(day) ? Color.white : Style.ink)
                                    .background(draft.weekdays.contains(day) ? Style.blue : Style.surface,
                                                in: RoundedRectangle(cornerRadius: 11))
                            }.buttonStyle(.plain)
                                .accessibilityAddTraits(draft.weekdays.contains(day) ? .isSelected : [])
                        }
                    }
                } else if repeatMode == 2 {
                    DatePicker("提醒日期", selection: $date, in: Clock.local.startOfDay(for: Date())...,
                               displayedComponents: .date)
                }
                Toggle("开启提醒", isOn: $draft.enabled).accessibilityIdentifier("enableAlarm")
            } header: { Text("重复") }
            footer: {
                Text("药片需在「剩余药量」手动划掉。"
                    + (original != nil ? "修改计划将取消此药正在等待的稍后提醒。" : ""))
            }
            if original != nil {
                Button("删除计划", role: .destructive) { confirmDelete = true }
            }
        }
        .onChange(of: repeatMode) { mode in
            if mode == 1 && draft.weekdays.count == 7 { draft.weekdays.removeAll() }
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            Button("保存提醒", action: save).buttonStyle(Primary())
                .disabled(store.busy).accessibilityIdentifier("saveReminder")
                .padding(.horizontal, 18).padding(.vertical, 10).background(.regularMaterial)
        }
        .navigationTitle(original == nil || original?.boardOnly == true ? "添加提醒" : "编辑提醒")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("取消") { dismiss() }.disabled(store.busy).accessibilityIdentifier("cancelPlan")
            }
        }
        .interactiveDismissDisabled(store.busy)
        .sheet(isPresented: $pickTime) { timePicker }
        .confirmationDialog("删除提醒和关联药板？已产生的服药记录会保留。", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("删除计划", role: .destructive) {
                Task {
                    if await store.update({ data, _ in data.delete(draft.id) }) { dismiss() }
                }
            }
        }
    }

    private var timePicker: some View {
        let m = Clock.minute(selection)
        let repeated = draft.slots.contains { $0.minute == m && $0.id != editingID }
        return VStack(spacing: 6) {
            HStack {
                Button("取消") { pickTime = false }
                Spacer()
                Text("提醒时间").font(.headline)
                Spacer()
                Button("确定") {
                    if let i = draft.slots.firstIndex(where: { $0.id == editingID }) { draft.slots[i].minute = m }
                    else { draft.slots.append(Slot(minute: m)) }
                    draft.slots.sort { $0.minute < $1.minute }
                    pickTime = false
                }.bold().disabled(repeated).accessibilityIdentifier("acceptTime")
            }.padding(.horizontal, 22)
            if repeated { Text("这个时间已添加").font(.caption).foregroundStyle(.orange) }
            DatePicker("提醒时间", selection: $selection, displayedComponents: .hourAndMinute)
                .labelsHidden().datePickerStyle(.wheel).environment(\.locale, Locale(identifier: "zh_CN"))
        }.presentationDetents([.height(315)]).presentationDragIndicator(.visible)
    }

    private func choose(_ slot: Slot?) {
        editingID = slot?.id
        if let slot { selection = Clock.at(Date(), slot.minute) ?? Date() }
        else { selection = Date().addingTimeInterval(300) }
        pickTime = true
    }

    private func save() {
        var result = draft
        guard !draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            store.error = "请填写药名。"; return
        }
        guard !draft.slots.isEmpty else { store.error = "请选择提醒时间。"; return }
        if repeatMode == 0 { result.weekdays = Set(1...7) }
        result.oneDay = repeatMode == 2 ? Clock.key(date) : nil
        do {
            if result.board == nil && !quantity.isEmpty { result.board = try Board(Int(quantity) ?? 0) }
        } catch { store.error = error.localizedDescription; return }
        Task {
            if await store.update({ try $0.save(result, at: $1) }) { dismiss() }
        }
    }
}
