import SwiftUI

// Stylized voxel theme. Clean modern UI with soft gradients, rounded
// corners and soft shadows. Voxel blocks appear only as small beveled
// accents, like a soft lit 3D render rather than flat pixel texture.

enum BlockKind { case grass, dirt, stone, wood, planks, sand, leaves, obsidian, cherry, caveStone }

enum Palette {
    static let navyDeep = Color(red: 0.04, green: 0.06, blue: 0.18)
    static let navy = Color(red: 0.08, green: 0.10, blue: 0.28)
    static let violet = Color(red: 0.30, green: 0.20, blue: 0.52)
    static let ink = Color(red: 0.13, green: 0.15, blue: 0.26)
    static let grass = Color(red: 0.35, green: 0.78, blue: 0.32)
    static let grassDeep = Color(red: 0.16, green: 0.55, blue: 0.24)
    static let gold = Color(red: 1.0, green: 0.85, blue: 0.52)
    static let goldDeep = Color(red: 0.97, green: 0.62, blue: 0.16)
    static let cherry = Color(red: 0.90, green: 0.52, blue: 0.72)
    static let sky = Color(red: 0.35, green: 0.65, blue: 1.0)

    // Adaptive surfaces. Light keeps the frosted white panels, dark
    // swaps in deep navy frosted panels with soft white ink.
    static func ink(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.93, green: 0.94, blue: 1.0) : ink
    }
    static func panelColors(_ scheme: ColorScheme) -> [Color] {
        scheme == .dark
            ? [Color(red: 0.11, green: 0.13, blue: 0.32).opacity(0.97),
               Color(red: 0.07, green: 0.09, blue: 0.24).opacity(0.97)]
            : [Color.white.opacity(0.96),
               Color(red: 0.96, green: 0.97, blue: 1.0).opacity(0.92)]
    }
    static func cardFill(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.14, green: 0.16, blue: 0.36) : Color.white.opacity(0.96)
    }
    static func columnFill(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.08, green: 0.10, blue: 0.27).opacity(0.75)
                        : Color.white.opacity(0.55)
    }
    static func windowColors(_ scheme: ColorScheme) -> [Color] {
        scheme == .dark
            ? [Color(red: 0.05, green: 0.06, blue: 0.17),
               Color(red: 0.07, green: 0.08, blue: 0.22),
               Color(red: 0.05, green: 0.11, blue: 0.16)]
            : [Color(red: 0.93, green: 0.94, blue: 1.0),
               Color(red: 0.88, green: 0.92, blue: 0.98),
               Color(red: 0.90, green: 0.96, blue: 0.92)]
    }

    static func accent(for kind: BlockKind) -> Color {
        switch kind {
        case .grass, .leaves: return grass
        case .dirt, .wood, .planks: return Color(red: 0.72, green: 0.50, blue: 0.30)
        case .sand: return gold
        case .cherry: return cherry
        case .obsidian, .caveStone: return violet
        case .stone: return Color(red: 0.55, green: 0.58, blue: 0.72)
        }
    }
}

// Small beveled isometric cube, the one voxel motif used as an accent.
struct VoxelCube: View {
    var top: Color = Palette.grass
    var left: Color = Color(red: 0.52, green: 0.36, blue: 0.22)
    var right: Color = Color(red: 0.40, green: 0.27, blue: 0.17)
    var size: CGFloat = 34

    var body: some View {
        Canvas { context, canvasSize in
            let w = canvasSize.width
            let h = canvasSize.height
            let cx = w / 2
            let topY = h * 0.04
            let midY = h * 0.30
            let botY = h * 0.96
            let leftX = w * 0.04
            let rightX = w * 0.96
            func poly(_ points: [CGPoint], _ color: Color) {
                var path = Path()
                path.move(to: points[0])
                for point in points.dropFirst() { path.addLine(to: point) }
                path.closeSubpath()
                context.fill(path, with: .linearGradient(
                    Gradient(colors: [color.opacity(1), color.opacity(0.82)]),
                    startPoint: CGPoint(x: cx, y: topY),
                    endPoint: CGPoint(x: cx, y: botY)))
            }
            // Left and right faces, then the lit top face.
            poly([CGPoint(x: leftX, y: midY), CGPoint(x: cx, y: h * 0.56),
                  CGPoint(x: cx, y: botY), CGPoint(x: leftX, y: h * 0.70)], left)
            poly([CGPoint(x: rightX, y: midY), CGPoint(x: cx, y: h * 0.56),
                  CGPoint(x: cx, y: botY), CGPoint(x: rightX, y: h * 0.70)], right)
            poly([CGPoint(x: cx, y: topY), CGPoint(x: rightX, y: midY),
                  CGPoint(x: cx, y: h * 0.56), CGPoint(x: leftX, y: midY)], top)
            // Soft highlight along the top edge.
            var shine = Path()
            shine.move(to: CGPoint(x: leftX + 2, y: midY))
            shine.addLine(to: CGPoint(x: cx, y: topY + 2))
            shine.addLine(to: CGPoint(x: rightX - 2, y: midY))
            context.stroke(shine, with: .color(.white.opacity(0.55)), lineWidth: 1.6)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.30), radius: 5, x: 0, y: 3)
    }
}

// Clean frosted panel with a soft shadow and a slim voxel accent strip.
// If the user supplied a matching texture image, the strip shows that
// texture instead of the plain accent color.
struct BlockPanel<Content: View>: View {
    var kind: BlockKind = .planks
    var dark: Bool = false
    @Environment(\.colorScheme) var scheme
    @EnvironmentObject var assets: UserAssetStore
    @ViewBuilder var content: Content

    private var textureName: String? {
        switch kind {
        case .grass, .leaves: return "grass"
        case .dirt: return "dirt"
        case .stone, .caveStone: return "stone"
        case .wood, .planks: return "wood"
        case .cherry: return "cherry"
        case .sand, .obsidian: return nil
        }
    }

    var body: some View {
        content
            .foregroundStyle(dark ? Color.white : Palette.ink(scheme))
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(dark
                              ? AnyShapeStyle(LinearGradient(
                                    colors: [Palette.navy, Palette.navyDeep],
                                    startPoint: .topLeading, endPoint: .bottomTrailing))
                              : AnyShapeStyle(LinearGradient(
                                    colors: Palette.panelColors(scheme),
                                    startPoint: .topLeading, endPoint: .bottomTrailing)))
                    // Grass block motif: a slim lit strip along the top
                    // edge, or the user supplied texture when present.
                    if let textureName, let texture = assets.image(named: textureName) {
                        Image(nsImage: texture)
                            .resizable()
                            .interpolation(.none)
                            .scaledToFill()
                            .frame(width: 76, height: 13)
                            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .stroke(Color.white.opacity(0.45), lineWidth: 1)
                            )
                            .shadow(color: .black.opacity(0.18), radius: 3, x: 0, y: 2)
                            .padding(.leading, 18)
                            .padding(.top, 7)
                    } else {
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(LinearGradient(colors: [Palette.accent(for: kind),
                                                          Palette.accent(for: kind).opacity(0.55)],
                                                 startPoint: .leading, endPoint: .trailing))
                            .frame(width: 54, height: 5)
                            .padding(.leading, 18)
                            .padding(.top, 9)
                    }
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(dark || scheme == .dark ? Color.white.opacity(0.16) : Color.white.opacity(0.7), lineWidth: 1)
            )
            .shadow(color: Palette.navyDeep.opacity(dark || scheme == .dark ? 0.45 : 0.14),
                    radius: 16, x: 0, y: 8)
    }
}

// Gold hero button with a soft shadow, or a grass green variant.
struct PixelButton: View {
    var title: String
    var icon: String = "square.fill"
    var gold: Bool = true
    var action: () -> Void
    @EnvironmentObject var store: PlannerStore
    @State private var hovering = false

    var body: some View {
        Button {
            SoundManager.shared.play(.click, enabled: store.data.soundOn)
            action()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: icon)
                Text(title).font(.system(.body, design: .rounded).weight(.semibold))
                Image(systemName: "chevron.right").font(.caption.weight(.bold))
            }
            .foregroundStyle(gold ? Color(red: 0.20, green: 0.16, blue: 0.08) : .white)
            .padding(.horizontal, 18)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(LinearGradient(
                        colors: gold ? [Color(red: 1.0, green: 0.90, blue: 0.62), Palette.gold, Palette.goldDeep]
                                     : [Palette.grass, Palette.grassDeep],
                        startPoint: .top, endPoint: .bottom))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .stroke(Color.white.opacity(0.55), lineWidth: 1)
            )
            .shadow(color: (gold ? Palette.goldDeep : Palette.grassDeep).opacity(hovering ? 0.55 : 0.38),
                    radius: hovering ? 14 : 9, x: 0, y: 5)
            .scaleEffect(hovering ? 1.02 : 1.0)
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.15), value: hovering)
    }
}

struct HeartsView: View {
    var filled: Int
    var total: Int = 10
    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<total, id: \.self) { index in
                Image(systemName: index < filled ? "heart.fill" : "heart")
                    .foregroundStyle(index < filled
                                     ? Color(red: 0.96, green: 0.30, blue: 0.36)
                                     : Color.white.opacity(0.45))
                    .font(.system(size: 15, weight: .semibold))
                    .shadow(color: .black.opacity(0.35), radius: 3, x: 0, y: 1)
            }
        }
    }
}

struct XPBar: View {
    var progress: Double
    var level: Int
    // True on the sidebar, header art, and dark panels. False on
    // regular panels, where text follows the appearance instead.
    var onDark: Bool = true
    @Environment(\.colorScheme) var scheme
    private var levelColor: Color {
        onDark || scheme == .dark
            ? Color(red: 0.62, green: 0.98, blue: 0.45)
            : Palette.grassDeep
    }
    private var percentColor: Color {
        onDark ? Color.white.opacity(0.75)
               : (scheme == .dark ? Color.white.opacity(0.75)
                                  : Palette.ink.opacity(0.65))
    }
    var body: some View {
        VStack(spacing: 5) {
            HStack {
                Text("Level \(level)")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(levelColor)
                Spacer()
                Text("\(Int(min(1, max(0, progress)) * 100))%")
                    .font(.system(.caption2, design: .rounded).weight(.semibold))
                    .foregroundStyle(percentColor)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(onDark || scheme == .dark ? Color.black.opacity(0.40) : Palette.ink.opacity(0.16))
                    Capsule().stroke(onDark || scheme == .dark ? Color.white.opacity(0.35) : Palette.ink.opacity(0.25), lineWidth: 1)
                    Capsule()
                        .fill(LinearGradient(colors: [Color(red: 0.55, green: 0.98, blue: 0.35),
                                                      Color(red: 0.25, green: 0.80, blue: 0.30)],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: progress <= 0 ? 0 : max(10, min(1, progress) * geo.size.width))
                        .shadow(color: Palette.grass.opacity(0.8), radius: 6, x: 0, y: 0)
                }
            }
            .frame(height: 10)
        }
    }
}

struct TorchView: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 0.16)) { timeline in
            let tick = Double(Int(timeline.date.timeIntervalSince1970 * 6) % 4)
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [Color.orange.opacity(0.55), .clear],
                                         center: .center, startRadius: 2, endRadius: 20))
                    .frame(width: 40, height: 40)
                VStack(spacing: 1) {
                    Ellipse()
                        .fill(LinearGradient(colors: [Color(red: 1, green: 0.95, blue: 0.60),
                                                      Color.orange],
                                             startPoint: .top, endPoint: .bottom))
                        .frame(width: 9 + tick, height: 14)
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color(red: 0.45, green: 0.30, blue: 0.16))
                        .frame(width: 5, height: 16)
                }
            }
            .frame(width: 28, height: 42)
        }
    }
}

extension View {
    // Modern rounded display type. The chunky game headline lives only
    // in the scene header.
    func pixelTitle(_ size: CGFloat = 26) -> some View {
        font(.system(size: size, weight: .bold, design: .rounded))
    }
}
