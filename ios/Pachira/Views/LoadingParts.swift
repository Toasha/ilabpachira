import SwiftUI
import ImageIO

/// ローディングの芽(ユーザー作の GIF)を、そのまま動かす。
struct SproutAnimation: UIViewRepresentable {
    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView(image: Self.animatedImage)
        view.contentMode = .scaleAspectFit
        view.setContentHuggingPriority(.defaultLow, for: .horizontal)
        view.setContentHuggingPriority(.defaultLow, for: .vertical)
        view.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        view.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        return view
    }

    func updateUIView(_ uiView: UIImageView, context: Context) {}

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

/// 水が満ちていく帯(Web 版の3層の波)
struct WaterBar: View {
    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            GeometryReader { geo in
                ZStack {
                    wave(t: t, speed: 0.6, amp: 1.6, base: 0.42, size: geo.size)
                        .fill(Color(hex: 0x0284C7).opacity(0.45))
                    wave(t: t, speed: -0.9, amp: 1.3, base: 0.38, size: geo.size)
                        .fill(Color(hex: 0x06B6D4).opacity(0.65))
                    wave(t: t, speed: 1.3, amp: 1.0, base: 0.34, size: geo.size)
                        .fill(Color(hex: 0x38BDF8).opacity(0.85))
                }
                .clipShape(Capsule())
            }
            .padding(2.5)
            .inset(radius: 8)
        }
    }

    private func wave(t: Double, speed: Double, amp: CGFloat, base: CGFloat, size: CGSize) -> Path {
        Path { p in
            let y0 = size.height * base
            p.move(to: CGPoint(x: 0, y: size.height))
            for x in stride(from: 0, through: size.width, by: 2) {
                let y = y0 + amp * sin(CGFloat(x / 26) + CGFloat(t * speed * 3))
                p.addLine(to: CGPoint(x: x, y: y))
            }
            p.addLine(to: CGPoint(x: size.width, y: size.height))
            p.closeSubpath()
        }
    }
}
