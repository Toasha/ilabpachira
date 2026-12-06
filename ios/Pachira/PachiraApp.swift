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
                .preferredColorScheme(.light)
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

    var body: some View {
        Group {
            if store.hasLoadedOnce {
                TabView {
                    TodayView().tabItem { Label("チェック", systemImage: "checkmark.circle") }
                    CalendarScreen().tabItem { Label("カレンダー", systemImage: "calendar") }
                }
            } else {
                FirstLoadView()
            }
        }
        .animation(.easeInOut(duration: 0.35), value: store.hasLoadedOnce)
    }
}

/// 初めて開いた時だけ出す読み込み画面。2回目からは手元の記録をすぐ出す。
private struct FirstLoadView: View {
    @Environment(LogStore.self) private var store

    var body: some View {
        VStack(spacing: 14) {
            SproutAnimation()
                .frame(width: 96, height: 96)

            WaterBar()
                .frame(width: 140, height: 16)

            if store.syncState == .offline {
                Text("スプレッドシートにつながりません")
                    .font(.maru(15, relativeTo: .body))
                    .foregroundStyle(Theme.text)
                Button {
                    Task { await store.sync() }
                } label: {
                    Text("もう一度")
                        .font(.maru(15, relativeTo: .body))
                        .foregroundStyle(Theme.text)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 12)
                        .raised(radius: 22, depth: 5)
                }
                .buttonStyle(SoftPressStyle())
            } else {
                Text("記録を読み込んでいます")
                    .font(.maru(13, bold: false, relativeTo: .footnote))
                    .foregroundStyle(Theme.textMuted)
            }
        }
        .frame(width: 180)
        .padding(.vertical, 24)
        .padding(.horizontal, 16)
        .raised(radius: 26)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
    }
}
