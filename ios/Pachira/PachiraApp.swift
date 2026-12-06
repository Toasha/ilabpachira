import SwiftUI
import UIKit

@main
struct PachiraApp: App {
    @State private var store: LogStore

    init() {
        // タブバー: 選ばれていない側は薄い字、書体は丸ゴシック。
        // iOS 26 のガラスのタブバーは UITabBarItem.appearance() を見ないので、UITabBarAppearance で渡す。
        let muted = UIColor(Theme.textMuted)
        let selected = UIColor(Theme.green600)
        let font = UIFont(name: "ZenMaruGothic-Bold", size: 10) ?? .systemFont(ofSize: 10, weight: .semibold)
        let look = UITabBarAppearance()
        look.configureWithDefaultBackground()
        for layout in [look.stackedLayoutAppearance, look.inlineLayoutAppearance, look.compactInlineLayoutAppearance] {
            layout.normal.iconColor = muted
            layout.normal.titleTextAttributes = [.font: font, .foregroundColor: muted]
            layout.selected.iconColor = selected
            layout.selected.titleTextAttributes = [.font: font, .foregroundColor: selected]
        }
        UITabBar.appearance().standardAppearance = look
        UITabBar.appearance().scrollEdgeAppearance = look
        UITabBar.appearance().unselectedItemTintColor = muted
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

struct RootView: View {
    @Environment(LogStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @State private var today = Date()
    @State private var selected = DayKey.key(for: Date())
    @State private var tab = Tab.check

    private enum Tab { case check, calendar }

    var body: some View {
        GeometryReader { geo in
            if store.hasLoadedOnce {
                if geo.size.width >= 700 {
                    VStack(spacing: 14) {
                        AppHeader().padding(.horizontal, 20)
                        HStack(spacing: 0) {
                            TodayView(today: today, selected: $selected, showsHeader: false)
                            Divider()
                            CalendarScreen(today: today, selection: $selected)
                        }
                    }
                    .background(Theme.bg.ignoresSafeArea())
                } else {
                    TabView(selection: $tab) {
                        TodayView(today: today, selected: $selected)
                            .tabItem { tabLabel("チェック", "checkmark.circle", on: tab == .check) }
                            .tag(Tab.check)
                        CalendarScreen(today: today)
                            .tabItem { tabLabel("カレンダー", "calendar", on: tab == .calendar) }
                            .tag(Tab.calendar)
                    }
                    .onChange(of: tab) { resetToToday() }
                }
            } else {
                FirstLoadView()
            }
        }
        .onChange(of: scenePhase) { if scenePhase == .active { resetToToday() } }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in resetToToday() }
        .animation(.easeInOut(duration: 0.35), value: store.hasLoadedOnce)
    }

    /// 印は色つきの絵として渡す(iOS 26 のガラスのタブバーは選ばれていない側の色の指定を見ないため)。字の色は変えられない
    private func tabLabel(_ title: String, _ symbol: String, on: Bool) -> some View {
        let color = UIColor(on ? Theme.green600 : Theme.textMuted)
        let image = UIImage(systemName: symbol)?.withTintColor(color, renderingMode: .alwaysOriginal) ?? UIImage()
        return Label { Text(title) } icon: { Image(uiImage: image) }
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
