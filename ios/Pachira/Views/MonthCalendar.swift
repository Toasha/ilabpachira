import SwiftUI

/// 月のカレンダー。日を押すと、その日が選ばれる(下の札がその日の記録になる)
struct MonthCalendar: View {
    let today: Date
    @Binding var selection: String
    /// 升目(曜日の行を含む)に使える高さ
    let gridHeight: CGFloat
    @State private var year: Int
    @State private var month: Int   // 1〜12
    @State private var slide: Edge = .trailing

    init(today: Date, selection: Binding<String>, gridHeight: CGFloat) {
        self.today = today
        _selection = selection
        self.gridHeight = gridHeight
        let date = DayKey.date(from: selection.wrappedValue) ?? today
        let c = DayKey.calendar.dateComponents([.year, .month], from: date)
        _year = State(initialValue: c.year ?? 2026)
        _month = State(initialValue: c.month ?? 1)
    }

    var body: some View {
        VStack(spacing: 10) {
            monthNav
            MonthGrid(year: year, month: month, height: gridHeight,
                      todayKey: DayKey.key(for: today), selected: selection) { key in
                withAnimation(.easeInOut(duration: 0.2)) { selection = key }
            }
            .id("\(year)-\(month)")
            .transition(.asymmetric(
                insertion: .move(edge: slide).combined(with: .opacity),
                removal: .move(edge: slide == .trailing ? .leading : .trailing).combined(with: .opacity)
            ))
            .padding(6)
            .clipped()
            .padding(-6)
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 30)
                .onEnded { v in
                    guard abs(v.translation.width) > abs(v.translation.height) else { return }
                    shiftMonth(v.translation.width < 0 ? 1 : -1)
                }
        )
        // 「きょうへ」やきょうに戻った時は、その日の月を出す
        .onChange(of: selection) { _, key in
            if let date = DayKey.date(from: key) { showMonth(containing: date) }
        }
    }

    private var isCurrentMonth: Bool {
        let c = DayKey.calendar.dateComponents([.year, .month], from: today)
        return c.year == year && c.month == month
    }

    private var monthNav: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("\(month)月")
                .font(.maru(40, bold: true, relativeTo: .largeTitle))
                .foregroundStyle(Theme.text)
                .contentTransition(.numericText())
            Text(String(year))
                .font(.maru(14, bold: false, relativeTo: .subheadline))
                .foregroundStyle(Theme.textMuted)
            Spacer()
            if !isCurrentMonth {
                Button("今月") { showMonth(containing: today) }
                    .font(.maru(13, relativeTo: .caption))
                    .foregroundStyle(Theme.green600)
                    .frame(minWidth: 44, minHeight: 44)
            }
            navButton("chevron.left", label: "前の月") { shiftMonth(-1) }
            navButton("chevron.right", label: "次の月") { shiftMonth(1) }
        }
        .padding(.horizontal, 6)
        .accessibilityElement(children: .contain)
    }

    private func navButton(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.text)
                .frame(width: 34, height: 34)
                .overlay(Circle().strokeBorder(Theme.text.opacity(0.18), lineWidth: 1))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func shiftMonth(_ delta: Int) {
        slide = delta > 0 ? .trailing : .leading
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            var m = month + delta, y = year
            if m < 1 { m = 12; y -= 1 }
            if m > 12 { m = 1; y += 1 }
            month = m; year = y
        }
    }

    private func showMonth(containing date: Date) {
        let c = DayKey.calendar.dateComponents([.year, .month], from: date)
        guard let y = c.year, let m = c.month, (y, m) != (year, month) else { return }
        slide = (y, m) > (year, month) ? .trailing : .leading
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            year = y; month = m
        }
    }
}

// MARK: - 月の升目

private struct MonthGrid: View {
    @Environment(LogStore.self) private var store
    let year: Int
    let month: Int
    let height: CGFloat
    let todayKey: String
    /// 選んだ日(下の札が指している日)
    let selected: String
    let onTap: (String) -> Void

    private let weekdays = ["日", "月", "火", "水", "木", "金", "土"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    struct Cell: Identifiable {
        let key: String
        let day: Int
        let inMonth: Bool
        var id: String { key }
    }

    private var cells: [Cell] {
        let cal = DayKey.calendar
        guard let first = cal.date(from: DateComponents(year: year, month: month, day: 1)),
              let range = cal.range(of: .day, in: .month, for: first) else { return [] }
        let lead = cal.component(.weekday, from: first) - 1
        let total = lead + range.count <= 35 ? 35 : 42
        return (0..<total).compactMap { i in
            guard let d = cal.date(byAdding: .day, value: i - lead, to: first) else { return nil }
            return Cell(key: DayKey.key(for: d), day: cal.component(.day, from: d), inMonth: cal.component(.month, from: d) == month)
        }
    }

    var body: some View {
        let days = cells
        let rowHeight = min(max((height - 24) / CGFloat(days.count / 7), 52), 110)
        VStack(spacing: 4) {
            LazyVGrid(columns: columns, spacing: 0) {
                ForEach(Array(weekdays.enumerated()), id: \.offset) { i, w in
                    Text(w)
                        .font(.maru(11, bold: false, relativeTo: .caption2))
                        .foregroundStyle(i == 0 || i == 6 ? Theme.green600 : Theme.textMuted)
                        .padding(.vertical, 4)
                }
            }
            LazyVGrid(columns: columns, spacing: 0) {
                ForEach(days) { cell in
                    let isFuture = cell.key > todayKey
                    Button { onTap(cell.key) } label: {
                        DayCell(cell: cell, entry: store.entry(for: cell.key), isToday: cell.key == todayKey,
                                isSelected: cell.key == selected, isFuture: isFuture)
                            .frame(minHeight: rowHeight)
                    }
                    .buttonStyle(PressStyle())
                    .disabled(isFuture || !cell.inMonth)
                }
            }
        }
    }
}

private struct DayCell: View {
    @Environment(\.colorScheme) private var colorScheme
    let cell: MonthGrid.Cell
    let entry: WateringEntry
    let isToday: Bool
    /// 濃い丸は「選んだ日」。選んでいない時のきょうは緑の字
    let isSelected: Bool
    let isFuture: Bool

    private var numberColor: Color {
        if isSelected { return .white }
        if isToday { return Theme.green600 }
        if isFuture { return Theme.textMuted.opacity(colorScheme == .dark ? 0.75 : 0.55) }
        return Theme.text
    }

    var body: some View {
        VStack(spacing: 6) {
            Text("\(cell.day)")
                .font(.maru(13, bold: isToday || isSelected, relativeTo: .footnote))
                .monospacedDigit()
                .foregroundStyle(numberColor)
                .padding(3)
                .frame(minWidth: 28, minHeight: 28)
                .background { if isSelected { Circle().fill(Theme.selectedDay) } }
            HStack(spacing: 3) {
                if entry.mist { KindIcon(kind: .mist, size: 11) }
                if entry.soil { KindIcon(kind: .soil, size: 11) }
            }
            .foregroundStyle(Theme.green500)
            Spacer(minLength: 0)
        }
        .padding(.top, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .overlay(alignment: .top) {
            Rectangle().fill(Theme.text.opacity(colorScheme == .dark ? 0.16 : 0.07)).frame(height: 1)
        }
        .opacity(cell.inMonth ? 1 : 0)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(isFuture ? [] : .isButton)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityHidden(!cell.inMonth)
    }

    private var accessibilityText: String {
        var parts = ["\(cell.day)日"]
        if isToday { parts.append("きょう") }
        if entry.mist { parts.append("葉水済み") }
        if entry.soil { parts.append("土への水やり済み") }
        return parts.joined(separator: "、")
    }
}
