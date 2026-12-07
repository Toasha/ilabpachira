import AVKit
import SwiftUI

/// ウィジェットの置き方の動画。アプリから直接は置けないので、手順を見せる。
/// 動画は ios/Guide(Remotion)から書き出したもの。明るい版と暗い版がある。
/// ホーム画面に移ると小窓(ピクチャインピクチャ)で流れ続けるので、見ながら置ける
struct GuideVideoView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(spacing: 4) {
            Text("ウィジェットの置き方")
                .font(.maru(17, relativeTo: .headline))
                .foregroundStyle(Theme.text)
            Text("ホーム画面に移っても、小さな窓で流れ続けます")
                .font(.maru(13, bold: false, relativeTo: .footnote))
                .foregroundStyle(Theme.textMuted)
                .multilineTextAlignment(.center)
            GuidePlayerView(player: .shared)
                .aspectRatio(720.0 / 1280.0, contentMode: .fit)
                .clipShape(.rect(cornerRadius: 28))
                .padding(.top, 16)
                .accessibilityLabel("ウィジェットを置く手順の動画")
            Spacer(minLength: 12)
            HStack(spacing: 24) {
                Link("サポート", destination: URL(string: "https://pachira.toasha.me/support.html")!)
                Link("プライバシーポリシー", destination: URL(string: "https://pachira.toasha.me/privacy.html")!)
            }
            .font(.maru(13, bold: false, relativeTo: .footnote))
            .foregroundStyle(Theme.textMuted)
            .frame(minHeight: 44)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
        .presentationDragIndicator(.visible)
        .onAppear { play() }
        // アプリが後ろに回るとき、iOS はアプリ切り替え用の画像をライトとダークの両方で撮るため、表示モードが一時的に切りかわる。
        // そのたびに動画を入れかえると小窓の中身が空になって閉じるので、前に出ているときだけ合わせる
        .onChange(of: colorScheme) {
            guard scenePhase == .active else { return }
            play()
        }
        .onChange(of: scenePhase) {
            guard scenePhase == .active else { return }
            play()
        }
        .onDisappear { GuidePlayer.shared.stopUnlessFloating() }
    }

    private func play() {
        GuidePlayer.shared.play(dark: colorScheme == .dark)
    }
}

/// プレーヤーはアプリに1つだけ置く。シートの中身が作り直されても同じものを使い続けるので、
/// ホーム画面に移ったときに画面が描き直されても、小窓が閉じない
final class GuidePlayer: NSObject {
    static let shared = GuidePlayer()

    let view = PlayerLayerView()
    private let queue = AVQueuePlayer()
    private var looper: AVPlayerLooper?
    private var pip: AVPictureInPictureController?
    private var current: String?

    private override init() {
        super.init()
        // ミュートにしない。動画には無音の音声が入っていて、音が「鳴っている」扱いのときだけ、ホーム画面に移っても小窓が残る
        view.playerLayer.player = queue
        view.playerLayer.videoGravity = .resizeAspect
        guard AVPictureInPictureController.isPictureInPictureSupported() else { return }
        let pip = AVPictureInPictureController(playerLayer: view.playerLayer)
        pip?.canStartPictureInPictureAutomaticallyFromInline = true
        self.pip = pip
    }

    /// 表示モードに合わせて、明るい版か暗い版を流す。変わったときだけ入れかえる
    func play(dark: Bool) {
        GuideAudio.activate()
        let name = dark ? "widget-guide-dark" : "widget-guide"
        // 小窓で流れている間は入れかえない(入れかえると小窓が閉じる)
        if name != current, pip?.isPictureInPictureActive != true,
           let url = Bundle.main.url(forResource: name, withExtension: "mp4") {
            current = name
            looper?.disableLooping()
            queue.removeAllItems()
            looper = AVPlayerLooper(player: queue, templateItem: AVPlayerItem(url: url))
        }
        queue.play()
    }

    /// シートを閉じたら止める。小窓で流れている間は止めない
    func stopUnlessFloating() {
        guard pip?.isPictureInPictureActive != true else { return }
        queue.pause()
        GuideAudio.deactivate()
    }
}

/// 音声の設定。時間がかかることがあり、メインスレッドで呼ぶと画面が固まるおそれがあるので、裏で順番に行う
private enum GuideAudio {
    private static let queue = DispatchQueue(label: "Pachira.GuideAudio")

    /// 小窓で流すには、再生用の音声の設定が要る(音は出さない)。
    /// ほかの音と混ぜる設定(.mixWithOthers)にすると、ホーム画面に移ったときに再生が止められて小窓が消える
    static func activate() {
        queue.async {
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
            try? AVAudioSession.sharedInstance().setActive(true)
        }
    }

    static func deactivate() {
        queue.async {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }
}

final class PlayerLayerView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }
    var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
}

private struct GuidePlayerView: UIViewRepresentable {
    let player: GuidePlayer
    func makeUIView(context: Context) -> PlayerLayerView { player.view }
    func updateUIView(_ uiView: PlayerLayerView, context: Context) {}
}
