import SwiftUI

// Living dashboard layer. Birds cross the header, small animals roam
// the meadow that fills empty dashboard space, and rare visitors pass
// through on a slow deterministic schedule. Everything is original
// shapes drawn in code. Creatures are clickable Easter eggs.

enum EggKind: String, CaseIterable {
    case bird
    case goldenBird
    case bunny
    case fox
    case sheep
    case chicken
    case cat
    case butterfly
    case firefly
    case shootingStar
    case rainbow
    case dragon

    var title: String {
        switch self {
        case .bird: return "Sky flock"
        case .goldenBird: return "Golden bird"
        case .bunny: return "Meadow bunny"
        case .fox: return "Wandering fox"
        case .sheep: return "Grazing sheep"
        case .chicken: return "Bold chicken"
        case .cat: return "Sunbathing cat"
        case .butterfly: return "Butterfly"
        case .firefly: return "Fireflies"
        case .shootingStar: return "Shooting star"
        case .rainbow: return "Rainbow arc"
        case .dragon: return "Distant dragon"
        }
    }

    var message: String {
        switch self {
        case .bird: return "The flock scatters in a happy spiral."
        case .goldenBird: return "A golden bird! Rare find, Scott."
        case .bunny: return "The bunny does a delighted hop."
        case .fox: return "The fox pretends it meant to do that."
        case .sheep: return "The sheep approves of your planning."
        case .chicken: return "The chicken lays a tiny XP egg."
        case .cat: return "The cat slow blinks. High honor."
        case .butterfly: return "The butterfly circles your cursor spot."
        case .firefly: return "The fireflies pulse in a tiny constellation."
        case .shootingStar: return "Make a wish. It counts double tonight."
        case .rainbow: return "Somewhere under that arc is a savings chest."
        case .dragon: return "A dragon passed far overhead. It nodded."
        }
    }
}

private func ambientHash(_ a: Int, _ b: Int) -> Int {
    var value = a &* 374761393 &+ b &* 668265263
    value = (value ^ (value >> 13)) &* 1274126177
    return abs(value ^ (value >> 16)) % 1000
}

private func cycleProgress(_ t: Double, period: Double, offset: Double) -> Double {
    let raw = (t + offset).truncatingRemainder(dividingBy: period) / period
    return raw < 0 ? raw + 1 : raw
}

// MARK: Header life: birds, butterflies, fireflies, rare sky events

struct HeaderLifeLayer: View {
    var isNight: Bool
    var isRainy: Bool
    var rareOn: Bool
    var onEgg: (EggKind) -> Void

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.08)) { timeline in
            let t = timeline.date.timeIntervalSince1970
            GeometryReader { geo in
                ZStack {
                    flock(t: t, size: geo.size)
                    if isNight {
                        fireflies(t: t, size: geo.size)
                    } else if !isRainy {
                        butterflies(t: t, size: geo.size)
                    }
                    if rareOn {
                        rareSkyEvent(t: t, size: geo.size)
                    }
                }
            }
        }
    }

    // A small flock crosses every 52 seconds, staggered in a loose V.
    // One bird in roughly every ninth crossing is golden.
    @ViewBuilder
    private func flock(t: Double, size: CGSize) -> some View {
        let crossing = Int(t / 52)
        let progress = cycleProgress(t, period: 52, offset: 0)
        let golden = ambientHash(crossing, 41) % 9 == 0
        if progress < 0.62 {
            ForEach(0..<6, id: \.self) { index in
                let lag = Double(index) * 0.018
                let p = max(0, progress - lag) / 0.62
                let lane = Double(index % 3) - 1
                let x = -60 + p * (size.width + 140)
                let y = size.height * 0.20 + lane * 26
                    + sin(t * 1.7 + Double(index) * 1.3) * 7
                    - Double(index) * 3
                let isGolden = golden && index == 0
                Button {
                    onEgg(isGolden ? .goldenBird : .bird)
                } label: {
                    BirdView(t: t + Double(index), golden: isGolden,
                             scale: index == 0 ? 1.15 : 0.85)
                        .frame(width: 46, height: 34)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .position(x: x, y: y)
                .help(isGolden ? "A golden bird" : "A passing bird")
            }
        }
    }

    @ViewBuilder
    private func butterflies(t: Double, size: CGSize) -> some View {
        ForEach(0..<3, id: \.self) { index in
            let seed = Double(index) * 37.0
            let x = size.width * (0.18 + 0.28 * Double(index))
                + sin(t * 0.45 + seed) * 46
            let y = size.height * 0.72 + cos(t * 0.8 + seed) * 20
            Button { onEgg(.butterfly) } label: {
                ButterflyView(t: t + seed, hue: index)
                    .frame(width: 34, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .position(x: x, y: y)
        }
    }

    @ViewBuilder
    private func fireflies(t: Double, size: CGSize) -> some View {
        ForEach(0..<14, id: \.self) { index in
            let seed = Double(index) * 19.0
            let x = Double(ambientHash(index, 7)) / 1000 * size.width
                + sin(t * 0.6 + seed) * 18
            let y = size.height * (0.45 + Double(ambientHash(index, 13)) / 1000 * 0.45)
                + cos(t * 0.9 + seed) * 12
            let glow = 0.35 + 0.65 * abs(sin(t * 1.8 + seed))
            Button { onEgg(.firefly) } label: {
                Circle()
                    .fill(Color(red: 1, green: 0.92, blue: 0.45).opacity(glow))
                    .frame(width: 7, height: 7)
                    .shadow(color: .yellow.opacity(glow), radius: 8)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .position(x: x, y: y)
        }
    }

    // One rare sky event may appear in each three minute slot. Most
    // slots stay empty, so a sighting feels like a surprise.
    @ViewBuilder
    private func rareSkyEvent(t: Double, size: CGSize) -> some View {
        let slot = Int(t / 180)
        let within = t.truncatingRemainder(dividingBy: 180)
        let roll = ambientHash(slot, 97) % 100
        if within > 24 && within < 36 && roll < 34 {
            let p = (within - 24) / 12
            if isNight && roll < 14 {
                Button { onEgg(.shootingStar) } label: {
                    ShootingStarView(progress: p)
                        .frame(width: 190, height: 90)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .position(x: size.width * (0.25 + 0.5 * p),
                          y: size.height * (0.14 + 0.20 * p))
            } else if !isNight && roll < 24 {
                Button { onEgg(.rainbow) } label: {
                    RainbowView(opacity: sin(p * Double.pi))
                        .frame(width: size.width * 0.72, height: size.height * 0.62)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .position(x: size.width * 0.58, y: size.height * 0.58)
            } else {
                Button { onEgg(.dragon) } label: {
                    DragonView(t: t)
                        .frame(width: 150, height: 64)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .position(x: -90 + p * (size.width + 200),
                          y: size.height * 0.16 + sin(t * 0.9) * 8)
            }
        }
    }
}

// MARK: Meadow that expands into empty dashboard space

struct AmbientMeadow: View {
    var isNight: Bool
    var onEgg: (EggKind) -> Void

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.08)) { timeline in
            let t = timeline.date.timeIntervalSince1970
            GeometryReader { geo in
                ZStack {
                    meadowBackdrop(size: geo.size)
                    roamers(t: t, size: geo.size)
                    if isNight {
                        meadowFireflies(t: t, size: geo.size)
                    }
                    VStack {
                        Spacer()
                        HStack {
                            Text("The meadow fills the quiet space. Tap a visitor.")
                                .font(.system(.caption, design: .rounded).weight(.semibold))
                                .foregroundStyle(.white.opacity(0.85))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(Color.black.opacity(0.22)))
                            Spacer()
                        }
                        .padding(14)
                    }
                }
            }
        }
        .frame(minHeight: 170)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.20), lineWidth: 1)
        )
        .shadow(color: Palette.navyDeep.opacity(0.28), radius: 18, x: 0, y: 10)
    }

    private func meadowBackdrop(size: CGSize) -> some View {
        Canvas { context, canvasSize in
            let skyTop = isNight
                ? Color(red: 0.03, green: 0.05, blue: 0.20)
                : Color(red: 0.36, green: 0.68, blue: 0.98)
            let skyBottom = isNight
                ? Color(red: 0.14, green: 0.14, blue: 0.38)
                : Color(red: 0.78, green: 0.92, blue: 1.0)
            context.fill(Path(CGRect(origin: .zero, size: canvasSize)),
                         with: .linearGradient(
                            Gradient(colors: [skyTop, skyBottom]),
                            startPoint: .zero,
                            endPoint: CGPoint(x: 0, y: canvasSize.height)))
            // Rolling hills, nearer and greener toward the bottom.
            for layer in 0..<3 {
                let baseY = canvasSize.height * (0.52 + Double(layer) * 0.15)
                let amp = 26.0 - Double(layer) * 5
                var path = Path()
                path.move(to: CGPoint(x: 0, y: canvasSize.height))
                var x = 0.0
                while x <= canvasSize.width {
                    let y = baseY - amp * (0.55 + 0.45 * sin(x * 0.010 + Double(layer) * 2.1))
                    path.addLine(to: CGPoint(x: x, y: y))
                    x += 22
                }
                path.addLine(to: CGPoint(x: canvasSize.width, y: canvasSize.height))
                path.closeSubpath()
                let greens: [Color] = isNight
                    ? [Color(red: 0.08, green: 0.20, blue: 0.18),
                       Color(red: 0.10, green: 0.28, blue: 0.20),
                       Color(red: 0.12, green: 0.36, blue: 0.22)]
                    : [Color(red: 0.45, green: 0.74, blue: 0.48),
                       Color(red: 0.32, green: 0.66, blue: 0.36),
                       Color(red: 0.24, green: 0.58, blue: 0.30)]
                context.fill(path, with: .color(greens[layer]))
            }
            // Flowers and grass tufts scattered on the near hill.
            for index in 0..<46 {
                let x = Double(ambientHash(index, 31)) / 1000 * canvasSize.width
                let y = canvasSize.height * (0.72 + Double(ambientHash(index, 37)) / 1000 * 0.24)
                if index % 4 == 0 {
                    let petal = index % 8 == 0
                        ? Color.white
                        : Color(red: 1, green: 0.82, blue: 0.36)
                    context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 7, height: 7)),
                                 with: .color(petal.opacity(isNight ? 0.55 : 0.95)))
                } else {
                    var blade = Path()
                    blade.move(to: CGPoint(x: x, y: y + 8))
                    blade.addQuadCurve(to: CGPoint(x: x + 3, y: y - 6),
                                       control: CGPoint(x: x, y: y))
                    context.stroke(blade,
                                   with: .color(Color(red: 0.20, green: 0.52, blue: 0.26)),
                                   lineWidth: 2)
                }
            }
        }
    }

    // Animals wander on slow looping paths, pause by easing, and flip
    // to face their direction of travel.
    @ViewBuilder
    private func roamers(t: Double, size: CGSize) -> some View {
        let kinds: [EggKind] = [.bunny, .fox, .sheep, .chicken, .cat]
        ForEach(Array(kinds.enumerated()), id: \.offset) { index, kind in
            let period = 64.0 + Double(index) * 17.0
            let p = cycleProgress(t, period: period, offset: Double(index) * 23.0)
            let eased = 0.5 - 0.5 * cos(p * Double.pi * 2)
            let goingRight = p < 0.5
            let lane = 0.66 + Double(index % 3) * 0.11
            let x = 56 + eased * max(80, size.width - 112)
            let hop = kind == .bunny ? abs(sin(t * 5.2)) * 9 : 0
            let bob = sin(t * 3.1 + Double(index) * 2.0) * 2
            let y = size.height * lane - hop + bob
            Button { onEgg(kind) } label: {
                AnimalView(kind: kind, t: t + Double(index) * 7)
                    .frame(width: 72, height: 56)
                    .scaleEffect(x: goingRight ? 1 : -1, y: 1)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .position(x: x, y: y)
            .help(kind.title)
        }
    }

    @ViewBuilder
    private func meadowFireflies(t: Double, size: CGSize) -> some View {
        ForEach(0..<10, id: \.self) { index in
            let seed = Double(index) * 23.0
            let x = Double(ambientHash(index, 53)) / 1000 * size.width
                + sin(t * 0.7 + seed) * 16
            let y = size.height * (0.35 + Double(ambientHash(index, 59)) / 1000 * 0.4)
                + cos(t + seed) * 10
            let glow = 0.35 + 0.65 * abs(sin(t * 2 + seed))
            Circle()
                .fill(Color(red: 1, green: 0.92, blue: 0.45).opacity(glow))
                .frame(width: 6, height: 6)
                .shadow(color: .yellow.opacity(glow), radius: 7)
                .position(x: x, y: y)
                .allowsHitTesting(false)
        }
    }
}

// MARK: Creature drawings

struct BirdView: View {
    var t: Double
    var golden: Bool
    var scale: Double

    var body: some View {
        let flap = sin(t * 14) * 0.55
        ZStack {
            Ellipse()
                .fill(golden ? Color(red: 1, green: 0.78, blue: 0.22)
                             : Color(red: 0.20, green: 0.34, blue: 0.58))
                .frame(width: 30, height: 17)
            Circle()
                .fill(golden ? Color(red: 1, green: 0.86, blue: 0.36)
                             : Color(red: 0.28, green: 0.46, blue: 0.72))
                .frame(width: 15, height: 15)
                .offset(x: 14, y: -6)
            Triangle()
                .fill(Color.orange)
                .frame(width: 10, height: 7)
                .rotationEffect(.degrees(90))
                .offset(x: 24, y: -5)
            WingShape()
                .fill(golden ? Color(red: 0.96, green: 0.62, blue: 0.14)
                             : Color(red: 0.14, green: 0.24, blue: 0.46))
                .frame(width: 26, height: 16)
                .rotationEffect(.degrees(-18 - flap * 38), anchor: .trailing)
                .offset(x: -3, y: -8)
            Circle().fill(.white).frame(width: 4, height: 4).offset(x: 17, y: -8)
        }
        .scaleEffect(scale)
        .shadow(color: .black.opacity(0.25), radius: 4, x: 0, y: 3)
    }
}

struct ButterflyView: View {
    var t: Double
    var hue: Int

    var body: some View {
        let flap = 0.35 + 0.65 * abs(sin(t * 10))
        let colors: [Color] = [.pink, .purple, .orange]
        ZStack {
            Ellipse().fill(colors[hue % 3].opacity(0.9))
                .frame(width: 16, height: 22)
                .scaleEffect(x: flap, y: 1)
                .offset(x: -8)
            Ellipse().fill(colors[hue % 3].opacity(0.75))
                .frame(width: 16, height: 22)
                .scaleEffect(x: flap, y: 1)
                .offset(x: 8)
            Capsule().fill(Color(red: 0.24, green: 0.16, blue: 0.30))
                .frame(width: 5, height: 20)
        }
    }
}

struct AnimalView: View {
    var kind: EggKind
    var t: Double

    private var bodyColor: Color {
        switch kind {
        case .bunny: return Color(red: 0.94, green: 0.92, blue: 0.96)
        case .fox: return Color(red: 0.92, green: 0.48, blue: 0.18)
        case .sheep: return Color(red: 0.96, green: 0.95, blue: 0.92)
        case .chicken: return Color.white
        case .cat: return Color(red: 0.42, green: 0.44, blue: 0.54)
        default: return .gray
        }
    }

    var body: some View {
        let step = sin(t * 6) * 3
        ZStack {
            // Legs
            ForEach([-13, 11], id: \.self) { dx in
                RoundedRectangle(cornerRadius: 3)
                    .fill(bodyColor.opacity(0.85))
                    .frame(width: 8, height: 16)
                    .offset(x: Double(dx), y: 20 + (dx < 0 ? step : -step) * 0.4)
            }
            // Tail
            tail.offset(x: -26, y: kind == .cat ? -14 : -4)
            // Body
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(bodyColor)
                .frame(width: kind == .sheep ? 48 : 44, height: 32)
                .overlay {
                    if kind == .sheep {
                        HStack(spacing: -8) {
                            ForEach(0..<4, id: \.self) { _ in
                                Circle().fill(.white).frame(width: 20, height: 20)
                            }
                        }
                        .offset(y: -10)
                    }
                }
            // Head
            Circle()
                .fill(kind == .sheep ? Color(red: 0.30, green: 0.26, blue: 0.30) : bodyColor)
                .frame(width: 26, height: 26)
                .offset(x: 25, y: -12)
            ears.offset(x: 25, y: -12)
            // Eye and nose or beak
            Circle().fill(.black).frame(width: 4, height: 4).offset(x: 31, y: -15)
            if kind == .chicken {
                Triangle().fill(Color.orange)
                    .frame(width: 11, height: 8)
                    .rotationEffect(.degrees(90))
                    .offset(x: 41, y: -11)
                Circle().fill(.red).frame(width: 9, height: 9).offset(x: 25, y: -27)
            } else {
                Ellipse().fill(Color.black.opacity(0.75))
                    .frame(width: 7, height: 5)
                    .offset(x: 38, y: -9)
            }
            if kind == .fox {
                Ellipse().fill(.white)
                    .frame(width: 18, height: 12)
                    .offset(x: 28, y: -4)
            }
        }
        .shadow(color: .black.opacity(0.28), radius: 5, x: 0, y: 4)
    }

    @ViewBuilder
    private var tail: some View {
        switch kind {
        case .bunny:
            Circle().fill(.white).frame(width: 14, height: 14)
        case .fox:
            Ellipse().fill(Color(red: 0.92, green: 0.48, blue: 0.18))
                .frame(width: 30, height: 15)
                .overlay(alignment: .leading) {
                    Circle().fill(.white).frame(width: 13, height: 13).offset(x: -4)
                }
                .rotationEffect(.degrees(-24))
        case .cat:
            Capsule().fill(bodyColor)
                .frame(width: 8, height: 34)
                .rotationEffect(.degrees(28 + sin(t * 2.4) * 10))
        case .chicken:
            Triangle().fill(Color(red: 0.92, green: 0.90, blue: 0.86))
                .frame(width: 18, height: 22)
                .rotationEffect(.degrees(-52))
        default:
            Circle().fill(.white).frame(width: 12, height: 12)
        }
    }

    @ViewBuilder
    private var ears: some View {
        switch kind {
        case .bunny:
            HStack(spacing: 5) {
                Capsule().fill(bodyColor).frame(width: 8, height: 30)
                Capsule().fill(bodyColor).frame(width: 8, height: 30)
            }
            .offset(y: -30)
        case .fox, .cat:
            HStack(spacing: 9) {
                Triangle().fill(bodyColor).frame(width: 12, height: 15)
                Triangle().fill(bodyColor).frame(width: 12, height: 15)
            }
            .offset(y: -17)
        default:
            EmptyView()
        }
    }
}

struct ShootingStarView: View {
    var progress: Double

    var body: some View {
        Canvas { context, size in
            let head = CGPoint(x: size.width * 0.82, y: size.height * 0.24)
            let tail = CGPoint(x: size.width * 0.08, y: size.height * 0.78)
            var trail = Path()
            trail.move(to: tail)
            trail.addLine(to: head)
            context.stroke(trail,
                           with: .linearGradient(
                            Gradient(colors: [.clear, .white]),
                            startPoint: tail, endPoint: head),
                           style: StrokeStyle(lineWidth: 4, lineCap: .round))
            let r = 7.0
            context.fill(Path(ellipseIn: CGRect(x: head.x - r, y: head.y - r,
                                                width: r * 2, height: r * 2)),
                         with: .color(.white))
        }
        .opacity(sin(progress * Double.pi))
    }
}

struct RainbowView: View {
    var opacity: Double

    var body: some View {
        Canvas { context, size in
            let colors: [Color] = [.red, .orange, .yellow, .green, .blue, .purple]
            let center = CGPoint(x: size.width / 2, y: size.height)
            for (index, color) in colors.enumerated() {
                let radius = size.width * 0.46 - Double(index) * 13
                var arc = Path()
                arc.addArc(center: center, radius: radius,
                           startAngle: .degrees(180), endAngle: .degrees(0),
                           clockwise: false)
                context.stroke(arc, with: .color(color.opacity(0.42 * opacity)),
                               style: StrokeStyle(lineWidth: 12, lineCap: .round))
            }
        }
    }
}

struct DragonView: View {
    var t: Double

    var body: some View {
        let flap = sin(t * 3.2) * 14
        ZStack {
            WingShape().fill(Color.black.opacity(0.55))
                .frame(width: 62, height: 34)
                .rotationEffect(.degrees(-16 - flap), anchor: .bottomTrailing)
                .offset(x: -18, y: -18)
            Ellipse().fill(Color.black.opacity(0.62))
                .frame(width: 86, height: 24)
            Circle().fill(Color.black.opacity(0.62))
                .frame(width: 24, height: 22)
                .offset(x: 48, y: -8)
            Triangle().fill(Color.black.opacity(0.62))
                .frame(width: 18, height: 12)
                .rotationEffect(.degrees(90))
                .offset(x: 64, y: -6)
            Capsule().fill(Color.black.opacity(0.55))
                .frame(width: 54, height: 9)
                .rotationEffect(.degrees(12))
                .offset(x: -62, y: 8)
            Circle().fill(Color(red: 1, green: 0.72, blue: 0.25))
                .frame(width: 5, height: 5)
                .offset(x: 52, y: -11)
        }
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct WingShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.minY),
                          control: CGPoint(x: rect.midX, y: rect.minY - rect.height * 0.25))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY),
                          control: CGPoint(x: rect.midX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

// Celebration burst shown where an Easter egg was tapped.
struct EggBurst: View {
    var kind: EggKind

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.05)) { timeline in
            let t = timeline.date.timeIntervalSince1970
            ZStack {
                ForEach(0..<10, id: \.self) { index in
                    let angle = Double(index) / 10 * Double.pi * 2
                    let radius = 22 + 14 * abs(sin(t * 3 + Double(index)))
                    Image(systemName: index % 3 == 0 ? "heart.fill" : "sparkle")
                        .foregroundStyle(index % 3 == 0 ? .pink : .yellow)
                        .offset(x: cos(angle) * radius, y: sin(angle) * radius)
                }
            }
        }
        .allowsHitTesting(false)
    }
}
