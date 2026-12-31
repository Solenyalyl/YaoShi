import SwiftUI

struct BoardCard: View {
    let plan: Plan
    let edit: () -> Void
    @State private var page = 0
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 5)

    var body: some View {
        VStack(spacing: 13) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(plan.name).font(.headline)
                    Text(plan.boardOnly ? "仅药板" : plan.timeText + (plan.enabled ? "" : " · 已暂停"))
                        .font(.caption).foregroundStyle(Style.muted)
                }
                Spacer(minLength: 6)
                if let b = plan.board {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("剩")
                        Text("\(b.left)").font(.title.bold()).monospacedDigit()
                        Text("/ \(b.total) 颗")
                    }.font(.subheadline).foregroundStyle(b.left == 0 ? Color.orange : Style.blue)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("剩余 \(b.left) 颗，共 \(b.total) 颗")
                        .accessibilityIdentifier("left-\(plan.name)")
                } else {
                    Button("设置颗数", action: edit).buttonStyle(.bordered)
                }
            }
            if let board = plan.board {
                let last = (board.total - 1) / 10
                let current = min(page, last)
                let start = current * 10
                LazyVGrid(columns: columns, spacing: 6) {
                    ForEach(start..<min(start + 10, board.total), id: \.self) { n in
                        PillCell(plan: plan, position: n, marked: board.crossed.contains(n))
                    }
                }
                .padding(.vertical, 10).padding(.horizontal, 4)
                .background(LinearGradient(colors: [Style.surface, Style.pale], startPoint: .top, endPoint: .bottom),
                            in: RoundedRectangle(cornerRadius: 15))
                HStack {
                    if last == 0 {
                        Text("已划掉 \(board.crossed.count) 颗").font(.caption).foregroundStyle(Style.muted)
                    } else {
                        HStack(spacing: 3) {
                            Button { page = current - 1 } label: {
                                Image(systemName: "chevron.left").frame(width: 38, height: 44)
                            }.disabled(current == 0).accessibilityLabel("上一板")
                            Text("\(current + 1) / \(last + 1)").font(.caption).monospacedDigit()
                            Button { page = current + 1 } label: {
                                Image(systemName: "chevron.right").frame(width: 38, height: 44)
                            }.disabled(current == last).accessibilityLabel("下一板")
                        }.font(.subheadline.bold())
                    }
                    Spacer(minLength: 4)
                    Button(action: edit) {
                        Label("调整药板", systemImage: "square.and.pencil")
                            .font(.subheadline.bold()).frame(minHeight: 44)
                    }.accessibilityIdentifier("adjust-" + plan.name)
                }.foregroundStyle(Style.blue).padding(.top, -7)
            }
        }.padding(.horizontal, 16).padding(.top, 16).padding(.bottom, plan.board == nil ? 16 : 6)
            .card().onChange(of: plan.board?.total) { total in
                page = min(page, (max(total ?? 1, 1) - 1) / 10)
            }
    }
}

private struct PillCell: View {
    @EnvironmentObject private var store: MedicineStore
    let plan: Plan
    let position: Int
    let marked: Bool
    @State private var lastDrag = Date.distantPast

    var body: some View {
        Button {
            guard Date().timeIntervalSince(lastDrag) > 0.3 else { return }
            store.mark(plan.id, position: position, crossed: !marked)
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    Circle().fill(LinearGradient(colors: [.white, Color(red: 0.81, green: 0.87, blue: 0.95)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                        .overlay(Circle().stroke(.white, lineWidth: 1.5))
                    Capsule().fill(LinearGradient(stops: [
                        .init(color: .white, location: 0), .init(color: .white, location: 0.44),
                        .init(color: Color(red: 0.70, green: 0.82, blue: 1), location: 0.49),
                        .init(color: Color(red: 0.37, green: 0.98, blue: 0.85), location: 0.50),
                        .init(color: Color(red: 0, green: 0.60, blue: 0.64), location: 1)
                    ], startPoint: .top, endPoint: .bottom))
                    .frame(width: 16, height: 29).rotationEffect(.degrees(39))
                    .saturation(marked ? 0 : 1).opacity(marked ? 0.42 : 1)
                    .shadow(color: Style.muted.opacity(0.25), radius: 2, y: 2)
                    if marked {
                        Capsule().fill(Color(red: 0.86, green: 0.27, blue: 0.31))
                            .frame(width: 40, height: 3).rotationEffect(.degrees(40))
                    }
                }.frame(width: 38, height: 38)
                Text("\(position + 1)").font(.caption2.monospacedDigit()).foregroundStyle(Style.muted)
            }.frame(maxWidth: .infinity, minHeight: 61).contentShape(Rectangle())
        }.buttonStyle(.plain)
            .accessibilityIdentifier("pill-\(plan.name)-\(position + 1)")
            .accessibilityLabel("\(plan.name) 第 \(position + 1) 颗")
            .accessibilityValue(marked ? "已划掉" : "未划掉")
            .accessibilityHint(marked ? "点按恢复" : "点按划掉")
            .simultaneousGesture(DragGesture(minimumDistance: 12, coordinateSpace: .global)
                .onChanged { _ in lastDrag = Date() }
                .onEnded { gesture in
                    lastDrag = Date()
                    let dx = abs(gesture.translation.width)
                    guard dx >= 12 && dx > abs(gesture.translation.height), !marked else { return }
                    store.mark(plan.id, position: position, crossed: true)
                })
    }
}

struct QuantityField: View {
    @Binding var value: String
    var label: String
    var body: some View {
        HStack {
            Text(label)
            TextField("输入颗数", text: $value).keyboardType(.numberPad)
                .multilineTextAlignment(.trailing).accessibilityIdentifier("quantity")
            Text("颗").foregroundStyle(.secondary)
        }
    }
}

struct BoardEditor: View {
    @EnvironmentObject private var store: MedicineStore
    @Environment(\.dismiss) private var dismiss
    let plan: Plan?
    @State private var name = ""
    @State private var quantity = ""
    @State private var replace = false
    @State private var confirmReset = false
    @State private var confirmRemove = false

    var body: some View {
        Form {
            Section {
                if let plan {
                    Text(plan.name).font(.headline)
                    if let b = plan.board {
                        LabeledContent("当前剩余", value: "\(b.left) 颗")
                        Picker("调整方式", selection: $replace) {
                            Text("补充药片").tag(false)
                            Text("重新设置").tag(true)
                        }.pickerStyle(.segmented)
                    }
                } else {
                    TextField("输入药品名称", text: $name).accessibilityIdentifier("boardName")
                }
            } header: { Text("药名") }
            Section {
                QuantityField(value: $quantity, label: plan?.board == nil || replace ? "现有颗数" : "新增颗数")
                HStack(spacing: 6) {
                    ForEach([6, 10, 12, 20, 30], id: \.self) { n in
                        Button { quantity = String(n) } label: {
                            Text("\(n)").frame(maxWidth: .infinity, minHeight: 32)
                        }.buttonStyle(.bordered).accessibilityIdentifier("quantity-\(n)")
                    }
                }
            } footer: {
                Text(plan == nil ? "只添加药板，不设置闹钟。" : replace ? "这会清空已有划痕，提醒和记录保留。" : "服药后手动划掉药片，补充时保留原来的划痕。")
            }
            Section {
                Button(replace ? "重新设置药板" : "保存药板") {
                    if replace { confirmReset = true } else { save() }
                }.buttonStyle(Primary()).disabled(store.busy)
                    .accessibilityIdentifier("saveBoard").listRowInsets(EdgeInsets())
            }
            if plan?.board != nil {
                Button("移除药板", role: .destructive) { confirmRemove = true }
            }
        }.scrollDismissesKeyboard(.interactively)
            .navigationTitle(plan == nil ? "添加药板" : plan?.board == nil ? "设置颗数" : "调整药板")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("取消") { dismiss() } } }
            .confirmationDialog("清空原有划痕并重设药板？", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("确认重设", role: .destructive, action: save)
            }
            .confirmationDialog("移除药板？已有的提醒和服药记录会保留。", isPresented: $confirmRemove, titleVisibility: .visible) {
                Button("移除药板", role: .destructive) {
                    if let p = plan, store.editBoard({ data in
                        if p.boardOnly { data.delete(p.id) }
                        else { try data.changePlan(p.id) { $0.board = nil } }
                    }) { dismiss() }
                }
            }
    }

    private func save() {
        if store.editBoard({ data in
            let n = Int(quantity) ?? 0
            if let p = plan {
                try data.changePlan(p.id) { current in
                    if current.board == nil || replace { current.board = try Board(n) }
                    else { try current.board?.add(n) }
                }
            } else {
                var new = Plan()
                new.name = name
                new.board = try Board(n)
                try data.save(new, at: Date())
            }
        }) { dismiss() }
    }
}
