import SwiftUI

/// A single keycap with sparkles and soap bubbles on a mint squircle.
/// Used both in the window and as the app icon.
struct AppIconView: View {
    var body: some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height)
            ZStack {
                RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.55, green: 0.93, blue: 0.78), Color(red: 0.07, green: 0.55, blue: 0.56)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: .black.opacity(0.25), radius: size * 0.02, y: size * 0.01)

                Bubble().frame(width: size * 0.13).offset(x: -size * 0.3, y: size * 0.26)
                Bubble().frame(width: size * 0.08).offset(x: -size * 0.33, y: size * 0.1)
                Bubble().frame(width: size * 0.06).offset(x: size * 0.33, y: size * 0.31)

                Keycap()
                    .frame(width: size * 0.5, height: size * 0.5)

                Sparkle()
                    .fill(.white)
                    .frame(width: size * 0.2, height: size * 0.2)
                    .offset(x: size * 0.26, y: -size * 0.26)
                Sparkle()
                    .fill(.white.opacity(0.9))
                    .frame(width: size * 0.1, height: size * 0.1)
                    .offset(x: size * 0.07, y: -size * 0.33)
            }
            .frame(width: size, height: size)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

/// A chunky keycap seen slightly from above: a darker base with a lighter, inset top face.
private struct Keycap: View {
    var body: some View {
        GeometryReader { proxy in
            let w = proxy.size.width
            ZStack(alignment: .top) {
                RoundedRectangle(cornerRadius: w * 0.2, style: .continuous)
                    .fill(Color(white: 0.82))
                    .shadow(color: .black.opacity(0.3), radius: w * 0.05, y: w * 0.04)
                RoundedRectangle(cornerRadius: w * 0.16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [.white, Color(white: 0.93)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .padding(.horizontal, w * 0.09)
                    .padding(.top, w * 0.05)
                    .padding(.bottom, w * 0.17)
                Image(systemName: "sparkles")
                    .font(.system(size: w * 0.32, weight: .bold))
                    .foregroundStyle(Color(red: 0.07, green: 0.55, blue: 0.56))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, w * 0.12)
            }
        }
    }
}

/// A four-pointed star with concave sides.
private struct Sparkle: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        let points = [
            CGPoint(x: c.x, y: c.y - r),
            CGPoint(x: c.x + r, y: c.y),
            CGPoint(x: c.x, y: c.y + r),
            CGPoint(x: c.x - r, y: c.y),
        ]
        var path = Path()
        path.move(to: points[0])
        for i in 1...4 {
            path.addQuadCurve(to: points[i % 4], control: c)
        }
        path.closeSubpath()
        return path
    }
}

private struct Bubble: View {
    var body: some View {
        GeometryReader { proxy in
            let d = proxy.size.width
            ZStack {
                Circle().fill(.white.opacity(0.18))
                Circle().strokeBorder(.white.opacity(0.75), lineWidth: max(1, d * 0.07))
                Circle()
                    .fill(.white.opacity(0.85))
                    .frame(width: d * 0.22, height: d * 0.22)
                    .offset(x: -d * 0.18, y: -d * 0.18)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

enum IconExporter {
    /// Writes the PNG sizes `iconutil` expects into `directory` (an `.iconset` folder).
    @MainActor
    static func export(to directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for base in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let pixels = base * scale
                let renderer = ImageRenderer(
                    content: AppIconView()
                        .padding(CGFloat(pixels) * 0.1)
                        .frame(width: CGFloat(pixels), height: CGFloat(pixels))
                )
                renderer.scale = 1
                guard let cgImage = renderer.cgImage else { continue }
                let rep = NSBitmapImageRep(cgImage: cgImage)
                guard let data = rep.representation(using: .png, properties: [:]) else { continue }
                let name = scale == 1 ? "icon_\(base)x\(base).png" : "icon_\(base)x\(base)@2x.png"
                try data.write(to: directory.appendingPathComponent(name))
            }
        }
    }
}
