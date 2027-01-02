import SwiftUI

// Stylized voxel hero scene, like a soft lit 3D render: smooth gradient
// sky, atmospheric hill layers, beveled terraces with lit top faces, a
// cabin with warm window glow, a pink cherry tree, a waterfall, and a
// stone foreground with torch glow. All art is drawn in code, original
// shapes only. Day is the bright version, dusk matches the reference
// mood, night goes deeper navy. Rain, snow, storm and fog still render.

private enum ScenePhase { case morning, day, dusk, night }

struct SceneHeader: View {
    var height: Double = 300
    var onEgg: (EggKind) -> Void = { _ in }
    @EnvironmentObject var store: PlannerStore
    @EnvironmentObject var assets: UserAssetStore
    @ObservedObject var weather: WeatherManager

    private var hour: Int { Calendar.current.component(.hour, from: Date()) }

    private var phase: ScenePhase {
        if let day = weather.isDayFromWeather, !day {
            return (hour >= 17 && hour < 21) ? .dusk : .night
        }
        switch hour {
        case 5..<10: return .morning
        case 10..<17: return .day
        case 17..<22: return .dusk
        default: return .night
        }
    }

    // The drawn scene treats morning as its bright daytime look.
    private var isDaylight: Bool { phase == .morning || phase == .day }

    // Bundled scene that matches the current phase.
    private var automaticFileName: String {
        switch phase {
        case .morning: return "header-sunrise"
        case .day: return "header-day"
        case .dusk: return "header-dusk"
        case .night: return "header-cave"
        }
    }

    // Header art to show, honoring the Settings picker. Automatic uses
    // the bundled scene for the time of day. My Own Art uses the file
    // from Pictures/BlockPlanner. Drawn Scene and any missing file fall
    // back to the scene drawn in code.
    private var headerArt: (image: NSImage, tint: Bool)? {
        switch store.data.headerArt {
        case .drawn:
            return nil
        case .own:
            guard let image = assets.image(named: "header") else { return nil }
            return (image, true)
        case .automatic:
            guard let image = BundledHeaderArt.image(named: automaticFileName) else {
                return nil
            }
            return (image, false)
        case .dusk, .sunrise, .cave, .day:
            guard let name = store.data.headerArt.bundledFileName,
                  let image = BundledHeaderArt.image(named: name) else {
                return nil
            }
            return (image, false)
        }
    }

    private var greeting: String {
        if hour < 12 { return "Good morning, Scott" }
        if hour < 18 { return "Good afternoon, Scott" }
        return "Good evening, Scott"
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.12)) { timeline in
            let t = timeline.date.timeIntervalSince1970
            ZStack {
                if let art = headerArt {
                    // Bundled scene or user supplied header art, with a
                    // readability gradient. Weather still animates over it.
                    GeometryReader { geo in
                        Image(nsImage: art.image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    }
                    if art.tint { phaseTint }
                    LinearGradient(colors: [Palette.navyDeep.opacity(0.38),
                                            Color.clear,
                                            Palette.navyDeep.opacity(0.42)],
                                   startPoint: .top, endPoint: .bottom)
                } else {
                    skyGradient
                    sceneCanvas(t: t)
                }
                blendedMoon(t: t, date: timeline.date)
                if store.data.ambientLife {
                    HeaderLifeLayer(isNight: !isDaylight,
                                    isRainy: weather.sky == .rain || weather.sky == .storm,
                                    rareOn: store.data.rareSurprises,
                                    onEgg: onEgg)
                }
                precipitation(t: t)
                VStack(spacing: 12) {
                    ChunkyHeadline(text: greeting, size: 36)
                    GoldChip(text: "\(store.data.locationName)  •  \(weather.summary)")
                    Spacer()
                    HStack(alignment: .bottom) {
                        HeartsView(filled: max(1, min(10, store.level + 4)))
                        Spacer()
                        XPBar(progress: store.xpProgress, level: store.level)
                            .frame(width: 220)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 20)
                .padding(.bottom, 16)
            }
            .frame(height: height)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(Color.white.opacity(0.18), lineWidth: 1)
            )
            .shadow(color: Palette.navyDeep.opacity(0.35), radius: 22, x: 0, y: 12)
        }
    }

    // MARK: Sky

    // Tint laid over user supplied header art so it follows the same
    // day, dusk and night cycle as the drawn scene.
    private var phaseTint: some View {
        let color: Color
        switch phase {
        case .morning, .day:
            color = Color.clear
        case .dusk:
            color = Color(red: 0.30, green: 0.16, blue: 0.52).opacity(0.28)
        case .night:
            color = Palette.navyDeep.opacity(0.48)
        }
        return Rectangle().fill(color)
    }

    private var skyGradient: some View {
        let colors: [Color]
        switch (phase, weather.sky) {
        case (.morning, .rain), (.morning, .storm), (.morning, .clouds), (.morning, .fog),
             (.day, .rain), (.day, .storm), (.day, .clouds), (.day, .fog):
            colors = [Color(red: 0.40, green: 0.52, blue: 0.70),
                      Color(red: 0.68, green: 0.76, blue: 0.86),
                      Color(red: 0.86, green: 0.89, blue: 0.92)]
        case (.morning, _), (.day, _):
            colors = [Color(red: 0.20, green: 0.55, blue: 0.97),
                      Color(red: 0.46, green: 0.78, blue: 1.0),
                      Color(red: 0.82, green: 0.93, blue: 1.0)]
        case (.dusk, .rain), (.dusk, .storm), (.dusk, .clouds), (.dusk, .fog):
            colors = [Color(red: 0.05, green: 0.07, blue: 0.22),
                      Color(red: 0.17, green: 0.15, blue: 0.36),
                      Color(red: 0.36, green: 0.25, blue: 0.44)]
        case (.dusk, _):
            colors = [Color(red: 0.03, green: 0.05, blue: 0.26),
                      Color(red: 0.14, green: 0.13, blue: 0.44),
                      Color(red: 0.38, green: 0.23, blue: 0.54),
                      Color(red: 0.68, green: 0.40, blue: 0.56)]
        case (.night, _):
            colors = [Color(red: 0.01, green: 0.02, blue: 0.14),
                      Color(red: 0.06, green: 0.08, blue: 0.28),
                      Color(red: 0.16, green: 0.15, blue: 0.38)]
        }
        return LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
    }

    // MARK: Scene canvas

    private func sceneCanvas(t: Double) -> some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let horizon = h * 0.58

            if !isDaylight { drawStars(context, size: size, t: t) }
            if isDaylight { drawSun(context, size: size) }
            drawClouds(context, size: size, t: t)

            // Atmospheric hill layers, nearer layers darker and warmer.
            drawHills(context, size: size, baseY: horizon + 4, amp: 82, seed: 3,
                      color: hillColor(layer: 0))
            drawHills(context, size: size, baseY: horizon + 22, amp: 58, seed: 11,
                      color: hillColor(layer: 1))
            drawHills(context, size: size, baseY: horizon + 40, amp: 38, seed: 23,
                      color: hillColor(layer: 2))

            // Beveled terraces with lit top faces.
            drawTerraces(context, size: size, topY: horizon + 34)

            drawGreenTree(context, x: w * 0.005, groundY: horizon + 52)
            drawCabin(context, x: w * 0.07, groundY: horizon + 56)
            drawCherryTree(context, x: w * 0.80, groundY: horizon + 54, t: t)

            // Stone foreground, then the waterfall sheet over it.
            drawStoneForeground(context, size: size, topY: h - 46)
            drawWaterfall(context, x: w * 0.63, topY: horizon + 50, bottomY: h - 8, t: t)
            drawTorchGlow(context, x: w * 0.30, y: h - 30)
            drawTorchGlow(context, x: w * 0.76, y: h - 26)
            drawFlora(context, size: size, horizon: horizon)

            if weather.sky == .fog {
                for band in 0..<3 {
                    let y = h * (0.34 + Double(band) * 0.18)
                    let rect = CGRect(x: -20, y: y, width: w + 40, height: 34)
                    context.fill(Path(roundedRect: rect, cornerRadius: 17),
                                 with: .color(Color.white.opacity(0.14)))
                }
            }
        }
    }

    private func hillColor(layer: Int) -> Color {
        switch phase {
        case .morning, .day:
            return [Color(red: 0.52, green: 0.72, blue: 0.68),
                    Color(red: 0.34, green: 0.60, blue: 0.46),
                    Color(red: 0.22, green: 0.48, blue: 0.32)][layer]
        case .dusk:
            return [Color(red: 0.13, green: 0.12, blue: 0.34),
                    Color(red: 0.16, green: 0.12, blue: 0.32),
                    Color(red: 0.19, green: 0.13, blue: 0.30)][layer]
        case .night:
            return [Color(red: 0.05, green: 0.06, blue: 0.20),
                    Color(red: 0.07, green: 0.07, blue: 0.22),
                    Color(red: 0.09, green: 0.08, blue: 0.22)][layer]
        }
    }

    private var grassTop: Color {
        isDaylight ? Color(red: 0.42, green: 0.82, blue: 0.32)
                      : Color(red: 0.28, green: 0.66, blue: 0.28)
    }
    private var grassEdge: Color {
        isDaylight ? Color(red: 0.30, green: 0.68, blue: 0.26)
                      : Color(red: 0.20, green: 0.52, blue: 0.22)
    }
    private var dirtSide: Color {
        isDaylight ? Color(red: 0.60, green: 0.42, blue: 0.26)
                      : Color(red: 0.47, green: 0.31, blue: 0.20)
    }
    private var stoneSide: Color {
        isDaylight ? Color(red: 0.56, green: 0.56, blue: 0.64)
                      : Color(red: 0.34, green: 0.33, blue: 0.47)
    }

    // MARK: Drawing helpers

    private func hash(_ a: Int, _ b: Int) -> Int {
        var value = a &* 374761393 &+ b &* 668265263
        value = (value ^ (value >> 13)) &* 1274126177
        return abs(value ^ (value >> 16)) % 100
    }

    private func fill(_ context: GraphicsContext, _ path: Path, _ color: Color) {
        context.fill(path, with: .color(color))
    }

    private func gradientFill(_ context: GraphicsContext, _ path: Path,
                              _ colors: [Color], from: CGPoint, to: CGPoint) {
        context.fill(path, with: .linearGradient(Gradient(colors: colors),
                                                 startPoint: from, endPoint: to))
    }

    private func glow(_ context: GraphicsContext, center: CGPoint, radius: Double,
                      color: Color, opacity: Double) {
        let rect = CGRect(x: center.x - radius, y: center.y - radius,
                          width: radius * 2, height: radius * 2)
        context.fill(Path(ellipseIn: rect), with: .radialGradient(
            Gradient(colors: [color.opacity(opacity), color.opacity(0)]),
            center: center, startRadius: 1, endRadius: radius))
    }

    private func drawStars(_ context: GraphicsContext, size: CGSize, t: Double) {
        for index in 0..<120 {
            let x = Double(hash(index, 7)) / 100 * size.width
            let y = Double(hash(index, 13)) / 100 * size.height * 0.50
            let twinkle = 0.45 + 0.55 * abs(sin(t * 1.4 + Double(index)))
            let r = 1.1 + Double(hash(index, 17) % 10) / 8
            fill(context, Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                 Color.white.opacity(twinkle))
        }
    }

    private func drawSun(_ context: GraphicsContext, size: CGSize) {
        let center = CGPoint(x: size.width * 0.88, y: 48)
        glow(context, center: center, radius: 62, color: .yellow, opacity: 0.55)
        fill(context, Path(ellipseIn: CGRect(x: center.x - 24, y: center.y - 24,
                                             width: 48, height: 48)),
             Color(red: 1, green: 0.93, blue: 0.45))
    }

    // The real moon, painted into the wallpaper rather than placed on
    // top of it. A large soft disc sits low in the center right sky,
    // tinted by dusk purple with a warm pink rim, veiled by haze over
    // its lower half and thin cloud wisps drifting across. Layered
    // translucent shapes give it a slight blur, so it reads as part of
    // the background art. No label anywhere. Faint by day, present at
    // dusk and night.
    private func blendedMoon(t: Double, date: Date) -> some View {
        Canvas { context, size in
            let visibility: Double
            switch phase {
            case .morning: visibility = 0.14
            case .day: visibility = 0.07
            case .dusk: visibility = 0.88
            case .night: visibility = 0.92
            }
            let veiled = (weather.sky == .clouds || weather.sky == .rain
                          || weather.sky == .storm || weather.sky == .fog)
                ? visibility * 0.62 : visibility
            let info = MoonPhase.info(at: date)
            let r = min(66.0, max(38.0, size.width * 0.058))
            let center = CGPoint(x: size.width * 0.68, y: size.height * 0.34)
            let discRect = CGRect(x: center.x - r, y: center.y - r,
                                  width: r * 2, height: r * 2)
            let disc = Path(ellipseIn: discRect)

            // Soft glow that melts into the sky, pink toward the horizon.
            glow(context, center: center, radius: r * 2.5,
                 color: Color(red: 0.86, green: 0.72, blue: 0.95),
                 opacity: 0.34 * veiled)
            glow(context, center: CGPoint(x: center.x, y: center.y + r * 0.55),
                 radius: r * 1.7,
                 color: Color(red: 0.98, green: 0.62, blue: 0.72),
                 opacity: 0.22 * veiled)

            // Earthshine side, barely darker than the sky behind it.
            context.fill(disc, with: .color(
                Color(red: 0.24, green: 0.22, blue: 0.46).opacity(0.34 * veiled)))

            // Lit part for the real phase. Waxing lights the right
            // side, waning lights the left side.
            let a = r * (1 - 2 * info.illumination)
            let side: Double = info.isWaxing ? 1 : -1
            func litPath(scale: Double) -> Path {
                var path = Path()
                let steps = 56
                for i in 0...steps {
                    let angle = -Double.pi / 2 + Double.pi * Double(i) / Double(steps)
                    let point = CGPoint(x: center.x + side * r * scale * cos(angle),
                                        y: center.y + r * scale * sin(angle))
                    if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
                for i in 0...steps {
                    let angle = Double.pi / 2 - Double.pi * Double(i) / Double(steps)
                    path.addLine(to: CGPoint(x: center.x + side * a * scale * cos(angle),
                                             y: center.y + r * scale * sin(angle)))
                }
                path.closeSubpath()
                return path
            }
            // Layered copies at growing size and falling opacity stand
            // in for a blur, so the limb has no hard edge.
            for (scale, alpha) in [(1.045, 0.16), (1.025, 0.24), (1.0, 0.62)] {
                context.fill(litPath(scale: scale), with: .linearGradient(
                    Gradient(colors: [
                        Color(red: 0.99, green: 0.94, blue: 0.88).opacity(alpha * veiled),
                        Color(red: 0.96, green: 0.82, blue: 0.82).opacity(alpha * veiled),
                        Color(red: 0.90, green: 0.66, blue: 0.76).opacity(alpha * veiled)
                    ]),
                    startPoint: CGPoint(x: center.x - r, y: center.y - r),
                    endPoint: CGPoint(x: center.x + r * 0.4, y: center.y + r)))
            }
            // Faint craters, clipped to the lit part.
            var clipped = context
            clipped.clip(to: litPath(scale: 1.0))
            let craters: [(Double, Double, Double)] = [
                (-0.34, -0.28, 0.20), (0.18, -0.42, 0.14), (0.30, 0.22, 0.24),
                (-0.12, 0.38, 0.16), (0.02, 0.02, 0.11)
            ]
            for (dx, dy, dr) in craters {
                let rect = CGRect(x: center.x + dx * r - dr * r,
                                  y: center.y + dy * r - dr * r,
                                  width: dr * r * 2, height: dr * r * 2)
                clipped.fill(Path(ellipseIn: rect), with: .color(
                    Color(red: 0.55, green: 0.48, blue: 0.62).opacity(0.16 * veiled)))
            }

            // Atmospheric haze rising over the lower half, as if the
            // moon sits behind the distant mountains and evening air.
            var haze = context
            haze.clip(to: Path(CGRect(x: center.x - r * 1.9, y: center.y - r * 1.2,
                                      width: r * 3.8, height: r * 2.6)))
            let hazeRect = CGRect(x: center.x - r * 1.9, y: center.y - r * 0.15,
                                  width: r * 3.8, height: r * 1.55)
            haze.fill(Path(hazeRect), with: .linearGradient(
                Gradient(colors: [
                    Color(red: 0.42, green: 0.30, blue: 0.62).opacity(0),
                    Color(red: 0.46, green: 0.32, blue: 0.64).opacity(0.38 * veiled),
                    Color(red: 0.52, green: 0.36, blue: 0.66).opacity(0.62 * veiled)
                ]),
                startPoint: CGPoint(x: center.x, y: hazeRect.minY),
                endPoint: CGPoint(x: center.x, y: hazeRect.maxY)))

            // Thin cloud wisps drifting slowly across the disc.
            for index in 0..<3 {
                let drift = (t * (4.5 + Double(index) * 1.6)
                             + Double(index) * 130)
                    .truncatingRemainder(dividingBy: r * 4.6) - r * 2.3
                let wy = center.y + (Double(index) - 1) * r * 0.42
                for layer in 0..<3 {
                    let grow = Double(layer) * 7
                    let rect = CGRect(x: center.x + drift - r * 1.25 - grow,
                                      y: wy - 7 - grow * 0.45,
                                      width: r * 2.5 + grow * 2,
                                      height: 14 + grow * 0.9)
                    context.fill(Path(roundedRect: rect, cornerRadius: rect.height / 2),
                                 with: .color(Color(red: 0.62, green: 0.52, blue: 0.78)
                                     .opacity((0.20 - Double(layer) * 0.055) * veiled)))
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func drawClouds(_ context: GraphicsContext, size: CGSize, t: Double) {
        let count = weather.sky == .clear ? 3 : 7
        for index in 0..<count {
            let speed = 5.0 + Double(index) * 1.8
            let baseX = Double(hash(index, 31)) / 100 * size.width
            let x = (baseX + t * speed).truncatingRemainder(dividingBy: size.width + 280) - 140
            let y = 22 + Double(hash(index, 41) % 44)
            let color: Color
            if weather.sky == .rain || weather.sky == .storm {
                color = Color(white: isDaylight ? 0.50 : 0.26).opacity(0.92)
            } else if isDaylight {
                color = Color.white.opacity(0.92)
            } else {
                color = Color(red: 0.34, green: 0.31, blue: 0.52).opacity(0.70)
            }
            // Soft rounded puffs.
            for puff in 0..<5 {
                let px = x + Double(puff) * 30
                let py = y + (puff % 2 == 0 ? 0 : 8)
                let rect = CGRect(x: px, y: py, width: 52, height: 26)
                fill(context, Path(roundedRect: rect, cornerRadius: 13), color)
            }
            let top = CGRect(x: x + 34, y: y - 12, width: 84, height: 28)
            fill(context, Path(roundedRect: top, cornerRadius: 14), color)
        }
    }

    private func drawHills(_ context: GraphicsContext, size: CGSize, baseY: Double,
                           amp: Double, seed: Int, color: Color) {
        // Smooth rolling silhouette with a faint atmospheric gradient.
        var path = Path()
        path.move(to: CGPoint(x: 0, y: size.height))
        var x = 0.0
        while x <= size.width {
            let wave = sin(x * 0.008 + Double(seed)) * 0.55
                + sin(x * 0.021 + Double(seed) * 2.3) * 0.45
            let y = baseY - amp * (0.55 + 0.45 * wave)
            if x == 0 {
                path.addLine(to: CGPoint(x: 0, y: y))
            } else {
                path.addLine(to: CGPoint(x: x, y: y))
            }
            x += 18
        }
        path.addLine(to: CGPoint(x: size.width, y: size.height))
        path.closeSubpath()
        gradientFill(context, path,
                     [color.opacity(0.88), color],
                     from: CGPoint(x: 0, y: baseY - amp),
                     to: CGPoint(x: 0, y: size.height))
        // Small round trees along the ridge.
        var tx = 30.0
        var column = 0
        while tx < size.width {
            if hash(column, seed) < 22 {
                let wave = sin(tx * 0.008 + Double(seed)) * 0.55
                    + sin(tx * 0.021 + Double(seed) * 2.3) * 0.45
                let ridgeY = baseY - amp * (0.55 + 0.45 * wave)
                fill(context, Path(CGRect(x: tx - 1.5, y: ridgeY - 12, width: 3, height: 12)), color)
                fill(context, Path(ellipseIn: CGRect(x: tx - 9, y: ridgeY - 30,
                                                     width: 18, height: 20)), color)
            }
            tx += 64
            column += 1
        }
    }

    private func drawTerraces(_ context: GraphicsContext, size: CGSize, topY: Double) {
        // Wide beveled slabs: lit grass top face, shaded dirt front.
        let slab = 92.0
        var x = -20.0
        var column = 0
        while x < size.width + slab {
            let level = [0, 0, 1, 1, 2, 2, 1, 2, 3, 2][column % 10]
            let top = topY + Double(level) * 15
            let front = CGRect(x: x, y: top + 10, width: slab + 2,
                               height: size.height - top)
            gradientFill(context, Path(front),
                         [dirtSide, dirtSide.opacity(0.78)],
                         from: CGPoint(x: x, y: top),
                         to: CGPoint(x: x, y: size.height))
            // Beveled top face, lighter where the light lands.
            var topFace = Path()
            topFace.move(to: CGPoint(x: x, y: top + 12))
            topFace.addLine(to: CGPoint(x: x + 14, y: top))
            topFace.addLine(to: CGPoint(x: x + slab + 2, y: top))
            topFace.addLine(to: CGPoint(x: x + slab - 12, y: top + 12))
            topFace.closeSubpath()
            gradientFill(context, topFace,
                         [grassTop, grassEdge],
                         from: CGPoint(x: x, y: top),
                         to: CGPoint(x: x, y: top + 14))
            // Soft speckles in the dirt.
            for dot in 0..<6 {
                let dx = x + 8 + Double(hash(column * 7 + dot, 3) % 74)
                let dy = top + 24 + Double(hash(column + dot, 5) % 44)
                fill(context, Path(ellipseIn: CGRect(x: dx, y: dy, width: 5, height: 4)),
                     dirtSide.opacity(0.55))
            }
            x += slab
            column += 1
        }
    }

    private func drawCabin(_ context: GraphicsContext, x: Double, groundY: Double) {
        let wall = Color(red: 0.68, green: 0.49, blue: 0.30)
        let wallShade = Color(red: 0.54, green: 0.37, blue: 0.22)
        let roof = Color(red: 0.40, green: 0.23, blue: 0.14)
        // Soft shadow on the grass.
        fill(context, Path(ellipseIn: CGRect(x: x - 8, y: groundY - 6, width: 140, height: 16)),
             Color.black.opacity(0.22))
        // Walls with a gentle vertical gradient.
        let walls = CGRect(x: x, y: groundY - 56, width: 122, height: 56)
        gradientFill(context, Path(roundedRect: walls, cornerRadius: 4),
                     [wall, wallShade],
                     from: CGPoint(x: x, y: groundY - 56),
                     to: CGPoint(x: x, y: groundY))
        for row in 0..<4 {
            let y = groundY - 44 + Double(row) * 13
            fill(context, Path(CGRect(x: x + 4, y: y, width: 114, height: 1.6)),
                 wallShade.opacity(0.55))
        }
        // Pitched roof with a lit ridge.
        var roofPath = Path()
        roofPath.move(to: CGPoint(x: x - 14, y: groundY - 54))
        roofPath.addLine(to: CGPoint(x: x + 61, y: groundY - 96))
        roofPath.addLine(to: CGPoint(x: x + 136, y: groundY - 54))
        roofPath.closeSubpath()
        gradientFill(context, roofPath,
                     [roof.opacity(0.92), roof],
                     from: CGPoint(x: x, y: groundY - 96),
                     to: CGPoint(x: x, y: groundY - 54))
        var ridge = Path()
        ridge.move(to: CGPoint(x: x - 14, y: groundY - 54))
        ridge.addLine(to: CGPoint(x: x + 61, y: groundY - 96))
        context.stroke(ridge, with: .color(Color.white.opacity(0.28)), lineWidth: 2.5)
        // Warm window glow spilling onto the wall.
        let windowCenter = CGPoint(x: x + 34, y: groundY - 28)
        glow(context, center: windowCenter, radius: 46,
             color: .orange, opacity: isDaylight ? 0.18 : 0.55)
        let window = CGRect(x: x + 18, y: groundY - 42, width: 32, height: 28)
        gradientFill(context, Path(roundedRect: window, cornerRadius: 3),
                     [Color(red: 1, green: 0.88, blue: 0.52),
                      Color(red: 1, green: 0.70, blue: 0.32)],
                     from: CGPoint(x: x, y: groundY - 42),
                     to: CGPoint(x: x, y: groundY - 14))
        fill(context, Path(CGRect(x: x + 32.5, y: groundY - 42, width: 3, height: 28)),
             wallShade)
        fill(context, Path(CGRect(x: x + 18, y: groundY - 29.5, width: 32, height: 3)),
             wallShade)
        // Door with a gold knob and a stone step.
        let door = CGRect(x: x + 78, y: groundY - 46, width: 27, height: 46)
        gradientFill(context, Path(roundedRect: door, cornerRadius: 3),
                     [Color(red: 0.36, green: 0.22, blue: 0.13),
                      Color(red: 0.27, green: 0.16, blue: 0.10)],
                     from: CGPoint(x: x, y: groundY - 46),
                     to: CGPoint(x: x, y: groundY))
        fill(context, Path(ellipseIn: CGRect(x: x + 97, y: groundY - 25, width: 5, height: 5)),
             Palette.gold)
        fill(context, Path(roundedRect: CGRect(x: x + 70, y: groundY, width: 44, height: 7),
                           cornerRadius: 3), stoneSide)
        drawTorchGlow(context, x: x + 64, y: groundY - 36)
    }

    private func drawGreenTree(_ context: GraphicsContext, x: Double, groundY: Double) {
        let leaf = isDaylight ? Color(red: 0.24, green: 0.60, blue: 0.26)
                                 : Color(red: 0.16, green: 0.44, blue: 0.22)
        let leafLight = isDaylight ? Color(red: 0.38, green: 0.76, blue: 0.34)
                                      : Color(red: 0.26, green: 0.60, blue: 0.30)
        fill(context, Path(roundedRect: CGRect(x: x + 30, y: groundY - 48, width: 13, height: 48),
                           cornerRadius: 4),
             Color(red: 0.40, green: 0.27, blue: 0.16))
        // Rounded canopy puffs with a lit upper layer.
        let puffs: [(Double, Double, Double)] = [
            (36, -104, 78), (8, -82, 54), (64, -80, 52), (36, -126, 56)
        ]
        for puff in puffs {
            let rect = CGRect(x: x + puff.0 - puff.2 / 2, y: groundY + puff.1 - puff.2 / 2,
                              width: puff.2, height: puff.2 * 0.86)
            gradientFill(context, Path(ellipseIn: rect),
                         [leafLight, leaf],
                         from: CGPoint(x: x, y: groundY - 140),
                         to: CGPoint(x: x, y: groundY - 50))
        }
    }

    private func drawCherryTree(_ context: GraphicsContext, x: Double, groundY: Double, t: Double) {
        let trunk = Color(red: 0.34, green: 0.23, blue: 0.19)
        fill(context, Path(roundedRect: CGRect(x: x + 60, y: groundY - 66, width: 15, height: 66),
                           cornerRadius: 5), trunk)
        var branch = Path()
        branch.move(to: CGPoint(x: x + 66, y: groundY - 58))
        branch.addQuadCurve(to: CGPoint(x: x + 30, y: groundY - 92),
                            control: CGPoint(x: x + 52, y: groundY - 84))
        context.stroke(branch, with: .color(trunk), lineWidth: 8)
        // Soft pink canopy puffs, lit from above.
        let pinks = [Color(red: 0.94, green: 0.62, blue: 0.78),
                     Color(red: 0.88, green: 0.50, blue: 0.70),
                     Color(red: 0.80, green: 0.40, blue: 0.64)]
        let puffs: [(Double, Double, Double)] = [
            (70, -116, 150), (16, -96, 88), (126, -98, 92),
            (70, -142, 104), (128, -130, 72), (14, -126, 66)
        ]
        for (index, puff) in puffs.enumerated() {
            let rect = CGRect(x: x + puff.0 - puff.2 / 2, y: groundY + puff.1 - puff.2 / 2,
                              width: puff.2, height: puff.2 * 0.82)
            gradientFill(context, Path(ellipseIn: rect),
                         [pinks[index % 3], pinks[(index + 1) % 3]],
                         from: CGPoint(x: x, y: groundY - 170),
                         to: CGPoint(x: x, y: groundY - 70))
        }
        // Blossom sparkle and drifting petals.
        for index in 0..<40 {
            let px = x - 6 + Double(hash(index, 61) % 160)
            let py = groundY - 158 + Double(hash(index, 67) % 76)
            fill(context, Path(ellipseIn: CGRect(x: px, y: py, width: 4, height: 4)),
                 Color.white.opacity(0.35))
        }
        for index in 0..<14 {
            let fall = (Double(hash(index, 71)) + t * 13).truncatingRemainder(dividingBy: 92)
            let px = x + Double(hash(index, 73) % 150) + sin(t + Double(index)) * 7
            let py = groundY - 88 + fall
            fill(context, Path(ellipseIn: CGRect(x: px, y: py, width: 6, height: 5)),
                 pinks[0].opacity(0.9))
        }
    }

    private func drawWaterfall(_ context: GraphicsContext, x: Double, topY: Double,
                               bottomY: Double, t: Double) {
        let deep = Color(red: 0.10, green: 0.36, blue: 0.88)
        let mid = Color(red: 0.20, green: 0.54, blue: 1.0)
        let light = Color(red: 0.55, green: 0.78, blue: 1.0)
        // Terrace pond with a soft sheen.
        let pond = CGRect(x: x - 74, y: topY - 12, width: 164, height: 15)
        gradientFill(context, Path(roundedRect: pond, cornerRadius: 7),
                     [light, mid],
                     from: CGPoint(x: x, y: topY - 12),
                     to: CGPoint(x: x, y: topY + 4))
        // Falling sheet with a vertical gradient and moving highlights.
        let sheet = CGRect(x: x, y: topY, width: 42, height: bottomY - topY)
        gradientFill(context, Path(roundedRect: sheet, cornerRadius: 8),
                     [mid, deep],
                     from: CGPoint(x: x, y: topY),
                     to: CGPoint(x: x, y: bottomY))
        for stripe in 0..<3 {
            let sx = x + 7 + Double(stripe) * 13
            let offset = (t * 110 + Double(stripe) * 30).truncatingRemainder(dividingBy: 64)
            var y = topY - 64 + offset
            while y < bottomY {
                let seg = CGRect(x: sx, y: max(topY, y), width: 5, height: 26)
                fill(context, Path(roundedRect: seg, cornerRadius: 2.5),
                     Color.white.opacity(0.45))
                y += 64
            }
        }
        // Mist and foam where it lands.
        glow(context, center: CGPoint(x: x + 21, y: bottomY - 4), radius: 34,
             color: .white, opacity: 0.35)
        for index in 0..<10 {
            let fx = x - 8 + Double(hash(index, 83) % 58)
            fill(context, Path(ellipseIn: CGRect(x: fx, y: bottomY - 6, width: 9, height: 6)),
                 Color.white.opacity(0.75))
        }
    }

    private func drawStoneForeground(_ context: GraphicsContext, size: CGSize, topY: Double) {
        // Smooth stone cliff with a soft top edge and gentle shading.
        var path = Path()
        path.move(to: CGPoint(x: 0, y: size.height))
        var x = 0.0
        while x <= size.width {
            let y = topY + sin(x * 0.012) * 7 + sin(x * 0.03 + 2) * 4
            path.addLine(to: CGPoint(x: x, y: y))
            x += 24
        }
        path.addLine(to: CGPoint(x: size.width, y: size.height))
        path.closeSubpath()
        gradientFill(context, path,
                     [stoneSide, stoneSide.opacity(0.72)],
                     from: CGPoint(x: 0, y: topY),
                     to: CGPoint(x: 0, y: size.height))
        // Cobble steps with lit tops down the left side.
        for step in 0..<5 {
            let sx = size.width * 0.15 + Double(step) * 30
            let sy = topY - 36 + Double(step) * 12
            let rect = CGRect(x: sx, y: sy, width: 34, height: 13)
            gradientFill(context, Path(roundedRect: rect, cornerRadius: 4),
                         [stoneSide.opacity(0.95), stoneSide.opacity(0.75)],
                         from: CGPoint(x: sx, y: sy),
                         to: CGPoint(x: sx, y: sy + 13))
            fill(context, Path(roundedRect: CGRect(x: sx + 3, y: sy + 2, width: 28, height: 3),
                               cornerRadius: 1.5),
                 Color.white.opacity(0.28))
        }
    }

    private func drawTorchGlow(_ context: GraphicsContext, x: Double, y: Double) {
        glow(context, center: CGPoint(x: x, y: y), radius: 40,
             color: .orange, opacity: isDaylight ? 0.20 : 0.55)
        // Flame and handle.
        let flame = CGRect(x: x - 4.5, y: y - 9, width: 9, height: 14)
        gradientFill(context, Path(ellipseIn: flame),
                     [Color(red: 1, green: 0.95, blue: 0.62), Color.orange],
                     from: CGPoint(x: x, y: y - 9),
                     to: CGPoint(x: x, y: y + 5))
        fill(context, Path(roundedRect: CGRect(x: x - 2.5, y: y + 5, width: 5, height: 14),
                           cornerRadius: 2),
             Color(red: 0.45, green: 0.30, blue: 0.16))
    }

    private func drawFlora(_ context: GraphicsContext, size: CGSize, horizon: Double) {
        for index in 0..<40 {
            let x = Double(hash(index, 97)) / 100 * size.width
            let y = horizon + 44 + Double(hash(index, 101) % 40)
            // Soft grass blades.
            for blade in 0..<3 {
                var path = Path()
                let bx = x + Double(blade) * 5
                path.move(to: CGPoint(x: bx, y: y))
                path.addQuadCurve(to: CGPoint(x: bx + Double(blade - 1) * 4, y: y - 15),
                                  control: CGPoint(x: bx, y: y - 8))
                context.stroke(path, with: .color(grassTop), lineWidth: 2.4)
            }
            if index % 6 == 0 {
                let petal = index % 12 == 0 ? Color.white : Color(red: 1, green: 0.86, blue: 0.38)
                fill(context, Path(ellipseIn: CGRect(x: x + 1, y: y - 23, width: 9, height: 9)),
                     petal)
                fill(context, Path(ellipseIn: CGRect(x: x + 3.5, y: y - 20.5, width: 4, height: 4)),
                     Color.orange)
            }
        }
    }

    // MARK: Precipitation

    @ViewBuilder
    private func precipitation(t: Double) -> some View {
        if weather.sky == .rain || weather.sky == .storm || weather.sky == .snow {
            Canvas { context, size in
                let snow = weather.sky == .snow
                for index in 0..<150 {
                    let xSeed = Double(hash(index, 103)) / 100 * size.width
                    let fall = snow ? 32.0 : 300.0
                    let y = (Double(hash(index, 107) % 400) + t * fall)
                        .truncatingRemainder(dividingBy: size.height + 30) - 15
                    let drift = snow ? sin(t + Double(index)) * 9 : -8
                    if snow {
                        let r = 2.2 + Double(hash(index, 109) % 10) / 6
                        fill(context, Path(ellipseIn: CGRect(x: xSeed + drift - r, y: y - r,
                                                             width: r * 2, height: r * 2)),
                             Color.white.opacity(0.95))
                    } else {
                        var path = Path()
                        path.move(to: CGPoint(x: xSeed, y: y))
                        path.addLine(to: CGPoint(x: xSeed + drift, y: y + 20))
                        context.stroke(path,
                                       with: .color(Color(red: 0.68, green: 0.84, blue: 1).opacity(0.8)),
                                       lineWidth: 1.8)
                    }
                }
                if weather.sky == .storm && Int(t) % 7 == 0 {
                    glow(context, center: CGPoint(x: size.width * 0.68, y: 90),
                         radius: 130, color: .yellow, opacity: 0.35)
                    var bolt = Path()
                    bolt.move(to: CGPoint(x: size.width * 0.70, y: 26))
                    bolt.addLine(to: CGPoint(x: size.width * 0.67, y: 84))
                    bolt.addLine(to: CGPoint(x: size.width * 0.71, y: 84))
                    bolt.addLine(to: CGPoint(x: size.width * 0.66, y: 146))
                    context.stroke(bolt, with: .color(.yellow), lineWidth: 4)
                }
            }
        }
    }
}

// Chunky display headline with a soft drop shadow, the one game type
// moment in an otherwise modern interface.
struct ChunkyHeadline: View {
    var text: String
    var size: CGFloat = 36

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: size, weight: .black, design: .rounded))
            .tracking(0.5)
            .foregroundStyle(
                LinearGradient(colors: [.white, Color(red: 0.88, green: 0.92, blue: 1.0)],
                               startPoint: .top, endPoint: .bottom)
            )
            .shadow(color: Palette.navyDeep.opacity(0.65), radius: 10, x: 0, y: 5)
    }
}

// Frosted gold chip for the weather summary.
struct GoldChip: View {
    var text: String

    var body: some View {
        HStack(spacing: 8) {
            VoxelCube(size: 18)
            Text(text)
                .font(.system(.body, design: .rounded).weight(.semibold))
        }
        .foregroundStyle(Color(red: 0.24, green: 0.18, blue: 0.08))
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .background(
            Capsule()
                .fill(LinearGradient(colors: [Color(red: 1, green: 0.91, blue: 0.66),
                                              Palette.gold],
                                     startPoint: .top, endPoint: .bottom))
        )
        .overlay(Capsule().stroke(Color.white.opacity(0.6), lineWidth: 1))
        .shadow(color: Palette.goldDeep.opacity(0.45), radius: 12, x: 0, y: 6)
    }
}
