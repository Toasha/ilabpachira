import SwiftUI

@main
struct PachiraApp: App {
    @State private var store: LogStore

    init() {
        TestMode.applyLaunchArguments()
        _store = State(initialValue: LogStore())
    }
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .tint(Theme.green600)
        }
        .onChange(of: scenePhase) { _, phase in
            // 開くたびに、ウィジェットで押した分を読み直し、みんなの記録を取りに行く
            if phase == .active {
                store.reloadFromDisk()
                Task { await store.sync() }
            }
        }
    }
}

/// 1ページ: 上にカレンダー、下に選んだ日と2つの札(片手で押せるように)。
/// 幅が広い時(iPhone Duo を開いた時)は、左に選んだ日と札、右にカレンダーの2列
struct RootView: View {
    @Environment(LogStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @State private var today = Date()
    @State private var selected = DayKey.key(for: Date())

    /// 升目以外(見出し・月の行・下の札など)の高さ。文字の大きさに合わせて伸ばす
    @ScaledMetric(relativeTo: .body) private var reservedTall: CGFloat = 376
    @ScaledMetric(relativeTo: .body) private var reservedWide: CGFloat = 130

    var body: some View {
        GeometryReader { geo in
            if store.hasLoadedOnce {
                ScrollView {
                    Group {
                        if geo.size.width >= 700 { wide(geo.size) } else { tall(geo.size) }
                    }
                    .frame(minHeight: geo.size.height, alignment: .top)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollIndicators(.hidden)
                .refreshable { await store.sync() }
                .background(Theme.bg.ignoresSafeArea())
            } else {
                FirstLoadView()
            }
        }
        .onChange(of: scenePhase) { if scenePhase == .active { resetToToday() } }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in resetToToday() }
        .animation(.easeInOut(duration: 0.35), value: store.hasLoadedOnce)
    }

    private func tall(_ size: CGSize) -> some View {
        VStack(spacing: 0) {
            AppHeader()
            MonthCalendar(today: today, selection: $selected,
                          gridHeight: max(size.height - reservedTall, 300))
                .padding(.top, 12)
            Spacer(minLength: 20)
            DayPanel(today: today, selected: $selected)
        }
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20)
        .padding(.bottom, 32)
    }

    private func wide(_ size: CGSize) -> some View {
        VStack(spacing: 14) {
            AppHeader()
            HStack(alignment: .top, spacing: 0) {
                // 札は下(持った手の親指が届くように)
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    DayPanel(today: today, selected: $selected)
                }
                .frame(maxWidth: 420, maxHeight: .infinity)
                .padding(.trailing, 20)
                Divider()
                MonthCalendar(today: today, selection: $selected,
                              gridHeight: max(size.height - reservedWide, 300))
                    .padding(.leading, 20)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 32)
        .frame(minHeight: size.height, alignment: .top)
    }

    private func resetToToday() {
        today = Date()
        selected = DayKey.key(for: today)
    }
}

/// 初めて開いた時だけ出す読み込み画面。2回目からは手元の記録をすぐ出す。
private struct FirstLoadView: View {
    @Environment(LogStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let failed = store.syncState == .offline
        VStack(spacing: 14) {
            SproutAnimation(plays: !reduceMotion && !failed)
                .frame(width: 96, height: 96)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("記録を読み込み中")
                .accessibilityHidden(failed)

            if failed {
                Text("記録を読み込めませんでした")
                    .font(.maru(15, bold: false, relativeTo: .body))
                    .foregroundStyle(Theme.textMuted)
                Button {
                    Task { await store.sync() }
                } label: {
                    Text("もう一度読み込む")
                        .font(.maru(15, bold: false, relativeTo: .body))
                        .foregroundStyle(Theme.text)
                        .padding(.horizontal, 22)
                        .frame(minHeight: 44)
                        .overlay(Capsule().strokeBorder(Theme.text.opacity(0.16), lineWidth: 1.5))
                        .contentShape(Capsule())
                }
                .buttonStyle(PressStyle())
            } else {
                WaterBar(paused: reduceMotion)
                    .frame(width: 100, height: 8)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
    }
}
