import SwiftUI

/// 명사수의 그림. 뒤에 있는 것부터 차례로 그린다.
@MainActor
struct ShooterScene {
    private static let steel = Color(white: 0.78)
    private static let yellow = Color(red: 1.0, green: 0.84, blue: 0.20)

    let context: GraphicsContext
    let size: CGSize
    /// 게임 좌표 1의 화면 길이
    let unit: CGFloat
    let game: ShooterGame

    private var center: CGPoint { CGPoint(x: size.width / 2, y: size.height / 2 + 0.04 * unit) }

    func draw() {
        drawTiles()
        drawPartitions()
        drawFlushPipe()
        drawUrinal()
        drawDrops()
        drawFlies()
        drawSelfDrops()
        if game.phase == .play { drawStream() }
    }

    // MARK: - 화장실

    private func drawTiles() {
        let tile: CGFloat = 56
        var lines = Path()
        for x in stride(from: center.x.truncatingRemainder(dividingBy: tile), to: size.width, by: tile) {
            lines.move(to: CGPoint(x: x, y: 0))
            lines.addLine(to: CGPoint(x: x, y: size.height))
        }
        for y in stride(from: center.y.truncatingRemainder(dividingBy: tile), to: size.height, by: tile) {
            lines.move(to: CGPoint(x: 0, y: y))
            lines.addLine(to: CGPoint(x: size.width, y: y))
        }
        context.stroke(lines, with: .color(.white.opacity(0.35)), lineWidth: 2)
    }

    private func drawPartitions() {
        for x in [-1.3, 0.9] {
            draw(box(x: x, y: -1.05, width: 0.4, height: 2.0, corner: 0.06), .stallDoor, line: 4)
        }
    }

    /// 물 내리는 관과 손잡이
    private func drawFlushPipe() {
        draw(box(x: -0.05, y: -1.6, width: 0.10, height: 0.7, corner: 0), Self.steel, line: 3)
        draw(box(x: 0, y: -1.17, width: 0.24, height: 0.07, corner: 0.035), Self.steel, line: 3)
        draw(box(x: -0.10, y: -1.20, width: 0.20, height: 0.13, corner: 0.04), Self.steel, line: 3)
    }

    private func drawUrinal() {
        let toScreen = CGAffineTransform(a: unit, b: 0, c: 0, d: unit, tx: center.x, ty: center.y)
        draw(Urinal.chin.applying(toScreen), Color(red: 0.80, green: 0.85, blue: 0.89), line: 4)
        draw(Urinal.body.applying(toScreen), .white, line: 4)

        let hole = Urinal.hole.applying(toScreen)
        let shade = Gradient(colors: [Color(red: 0.66, green: 0.74, blue: 0.81),
                                      Color(red: 0.90, green: 0.94, blue: 0.97)])
        context.fill(hole, with: .linearGradient(shade,
                                                 startPoint: onScreen(CGPoint(x: 0, y: -0.86)),
                                                 endPoint: onScreen(CGPoint(x: 0, y: 0.5))))
        context.stroke(hole, with: .color(.ink), lineWidth: 3)

        // 배수구
        let drain = CGRect(x: center.x - 0.15 * unit, y: center.y + 0.48 * unit, width: 0.30 * unit, height: 0.11 * unit)
        draw(Path(ellipseIn: drain), Self.steel, line: 2.5)
        for x in [-0.07, 0, 0.07] {
            let hole = CGRect(x: center.x + (x - 0.016) * unit, y: center.y + 0.519 * unit,
                              width: 0.032 * unit, height: 0.032 * unit)
            context.fill(Path(ellipseIn: hole), with: .color(.ink))
        }
    }

    // MARK: - 파리와 방울

    private func drawFlies() {
        // 시작하기 전에는 무엇을 맞히는지 보이게 한 마리만 그린다.
        let flies = game.phase == .ready ? [ShooterGame.Fly(position: CGPoint(x: 0, y: -0.2))] : game.flies
        let radius = game.stage.flyRadius
        for fly in flies {
            let position = onScreen(fly.position)
            context.draw(Text("🪰").font(.system(size: radius * 1.35 * unit)), at: position)
            guard fly.washed > 0 else { continue }

            var ring = Path()
            ring.addArc(center: position,
                        radius: (radius + 0.02) * unit,
                        startAngle: .degrees(-90),
                        endAngle: .degrees(-90 + 360 * fly.washed),
                        clockwise: false)
            context.stroke(ring, with: .color(.green), style: StrokeStyle(lineWidth: 6, lineCap: .round))
        }
    }

    /// 소변기 밖으로 튄 방울
    private func drawDrops() {
        for drop in game.drops {
            draw(oval(at: onScreen(drop), radiusX: 6, radiusY: 5), Self.yellow, line: 1.5, lineColor: .ink.opacity(0.5))
        }
    }

    /// 나한테 튄 방울. 화면에 크게 붙는다.
    private func drawSelfDrops() {
        for drop in game.selfDrops {
            let position = CGPoint(x: drop.x * size.width, y: drop.y * size.height)
            let radius = drop.size * unit
            draw(oval(at: position, radiusX: radius, radiusY: radius * 0.9), Self.yellow.opacity(0.92), line: 3)

            let shine = CGRect(x: position.x - radius * 0.5, y: position.y - radius * 0.55,
                               width: radius * 0.45, height: radius * 0.35)
            context.fill(Path(ellipseIn: shine), with: .color(.white))
        }
    }

    // MARK: - 줄기

    /// 화면 아래 가운데에서 닿는 곳까지
    private func drawStream() {
        let start = CGPoint(x: center.x, y: size.height + 12)
        let end = onScreen(game.landing)
        var stream = Path()
        stream.move(to: start)
        stream.addQuadCurve(to: end, control: CGPoint(x: (start.x + end.x) / 2, y: min(end.y, start.y) - 0.18 * unit))

        let width = 4 + 6 * game.power
        context.stroke(stream, with: .color(.ink), style: StrokeStyle(lineWidth: width + 5, lineCap: .butt))
        context.stroke(stream, with: .color(Self.yellow), style: StrokeStyle(lineWidth: width, lineCap: .round))
        draw(oval(at: end, radiusX: 11, radiusY: 8), Self.yellow, line: 3, lineColor: .white)

        // 손이 너무 빠르면 닿는 곳 둘레로 방울이 튄다.
        guard game.isRushWarning else { return }
        let splashes = [(-0.16, 0.04, 6.0), (-0.10, -0.12, 8.0), (0.02, -0.18, 6.0), (0.12, -0.10, 9.0), (0.17, 0.05, 6.0)]
        for (x, y, radius) in splashes {
            let position = CGPoint(x: end.x + x * unit, y: end.y + y * unit)
            draw(oval(at: position, radiusX: radius, radiusY: radius), Self.yellow, line: 2)
        }
    }

    // MARK: - 그리기 도구

    private func draw(_ path: Path, _ color: Color, line: CGFloat, lineColor: Color = .ink) {
        context.fill(path, with: .color(color))
        context.stroke(path, with: .color(lineColor), lineWidth: line)
    }

    private func onScreen(_ point: CGPoint) -> CGPoint {
        CGPoint(x: center.x + point.x * unit, y: center.y + point.y * unit)
    }

    private func box(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, corner: CGFloat) -> Path {
        Path(roundedRect: CGRect(x: center.x + x * unit, y: center.y + y * unit,
                                 width: width * unit, height: height * unit),
             cornerRadius: corner * unit)
    }

    private func oval(at position: CGPoint, radiusX: CGFloat, radiusY: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: position.x - radiusX, y: position.y - radiusY,
                               width: radiusX * 2, height: radiusY * 2))
    }
}
