import SwiftUI

/// 記録の種類の絵。土 = 鉢(SF Symbols に無いので図形で描く)、葉水 = 葉っぱ。
struct KindIcon: View {
    let kind: WateringKind
    var size: CGFloat

    var body: some View {
        switch kind {
        case .soil:
            PotShape()
                .frame(width: size * 0.92, height: size * 0.86)
                .frame(width: size, height: size)
        case .mist:
            Image(systemName: "leaf.fill")
                .font(.system(size: size * 0.82, weight: .semibold))
                .frame(width: size, height: size)
        }
    }
}

/// 植木鉢: 上のふち + 下すぼまりの胴
struct PotShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let w = r.width, h = r.height
        let rimH = h * 0.27
        let gap = h * 0.07
        // ふち
        p.addRoundedRect(in: CGRect(x: r.minX, y: r.minY, width: w, height: rimH),
                         cornerSize: CGSize(width: rimH * 0.3, height: rimH * 0.3), style: .continuous)
        // 胴(台形、底の角を丸く)
        let top = r.minY + rimH + gap
        let inset = w * 0.08
        let bottomInset = w * 0.2
        let c = h * 0.08
        p.move(to: CGPoint(x: r.minX + inset, y: top))
        p.addLine(to: CGPoint(x: r.maxX - inset, y: top))
        p.addLine(to: CGPoint(x: r.maxX - bottomInset + c * 0.3, y: r.maxY - c))
        p.addQuadCurve(to: CGPoint(x: r.maxX - bottomInset - c, y: r.maxY), control: CGPoint(x: r.maxX - bottomInset, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + bottomInset + c, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.minX + bottomInset - c * 0.3, y: r.maxY - c), control: CGPoint(x: r.minX + bottomInset, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// 見出しの芽(アイコンと同じ絵)
struct SproutMark: View {
    var body: some View {
        Image("SproutMark")
            .resizable()
            .interpolation(.high)
            .scaledToFit()
    }
}
