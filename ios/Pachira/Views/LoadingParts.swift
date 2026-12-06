import SwiftUI
import ImageIO

/// ローディングの芽(ユーザー作の GIF)を、そのまま動かす。
struct SproutAnimation: UIViewRepresentable {
    let plays: Bool

    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView()
        view.contentMode = .scaleAspectFit
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentHuggingPriority(.defaultLow, for: .vertical)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return view
    }

    func updateUIView(_ uiView: UIImageView, context: Context) {
        let image = plays ? Self.animatedImage : Self.animatedImage?.images?.last
        if uiView.image !== image { uiView.image = image }
    }

    private static let animatedImage: UIImage? = {
        guard let url = Bundle.main.url(forResource: "sprout", withExtension: "gif"),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        var frames: [UIImage] = []
        var duration: Double = 0
        for i in 0..<CGImageSourceGetCount(source) {
            guard let cg = CGImageSourceCreateImageAtIndex(source, i, nil) else { continue }
            frames.append(UIImage(cgImage: cg))
            let props = CGImageSourceCopyPropertiesAtIndex(source, i, nil) as? [CFString: Any]
            let gif = props?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
            let delay = (gif?[kCGImagePropertyGIFUnclampedDelayTime] as? Double)
                ?? (gif?[kCGImagePropertyGIFDelayTime] as? Double) ?? 0.1
            duration += max(delay, 0.02)
        }
        return UIImage.animatedImage(with: frames, duration: duration)
    }()
}

/// 芽の下で、淡い緑の水面がゆっくり揺れる。
struct WaterBar: View {
    let paused: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24, paused: paused)) { context in
            let t = paused ? 0 : context.date.timeIntervalSinceReferenceDate
            GeometryReader { geo in
                ZStack {
                    Theme.green200
                    wave(time: t, size: geo.size)
                        .fill(Theme.green400.opacity(0.6))
                }
                .clipShape(Capsule())
            }
        }
    }

    private func wave(time: Double, size: CGSize) -> Path {
        Path { p in
            let y0 = size.height * 0.42
            p.move(to: CGPoint(x: 0, y: size.height))
            for x in stride(from: 0, through: size.width, by: 2) {
                let y = y0 + 1.2 * sin(x / 26 + CGFloat(time * 1.8))
                p.addLine(to: CGPoint(x: x, y: y))
            }
            p.addLine(to: CGPoint(x: size.width, y: size.height))
            p.closeSubpath()
        }
    }
}
