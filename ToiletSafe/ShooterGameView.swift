import SwiftUI

// 명사수: 화면을 끌어서 줄기를 움직여 소변기 안 파리를 시간 안에 다 맞히면 다음 단계.
// 단계마다 파리가 늘고(최대 6), 작고 빨라지고, 줄기가 더 흔들린다. 3단계부터는 막판에 줄기가 약해져 처진다.
// 소변기 밖으로 튀면 "튐"이 차고 100%면 끝. 손을 너무 빨리 움직이면 나한테 튀어서 바로 끝.
// 좌표: 소변기 가운데가 (0,0), 가로 절반이 1. y는 아래로 +.

/// 정면에서 본 소변기: 위는 좁은 아치, 아래는 앞으로 나온 넓은 받침. 그림과 판정이 같은 모양을 씀
enum Urinal {
    static let body = shape(top: -1.02, shoulder: (0.50, -0.52), waist: (0.54, 0.12), lip: (0.76, 0.42), bottom: 0.86)
    static let hole = shape(top: -0.86, shoulder: (0.36, -0.46), waist: (0.40, 0.12), lip: (0.58, 0.38), bottom: 0.68)
    /// 파리가 다니는 곳 (구멍보다 조금 안쪽)
    static let room = shape(top: -0.72, shoulder: (0.25, -0.42), waist: (0.29, 0.10), lip: (0.40, 0.32), bottom: 0.50)
    /// 받침 아래 몸통
    static let chin: Path = {
        var p = Path()
        p.move(to: CGPoint(x: -0.74, y: 0.46))
        p.addCurve(to: CGPoint(x: -0.24, y: 1.10), control1: CGPoint(x: -0.68, y: 0.86), control2: CGPoint(x: -0.34, y: 0.90))
        p.addLine(to: CGPoint(x: 0.24, y: 1.10))
        p.addCurve(to: CGPoint(x: 0.74, y: 0.46), control1: CGPoint(x: 0.34, y: 0.90), control2: CGPoint(x: 0.68, y: 0.86))
        p.closeSubpath()
        return p
    }()

    private static func shape(top: Double, shoulder s: (Double, Double), waist w: (Double, Double),
                              lip l: (Double, Double), bottom: Double) -> Path {
        func pt(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: y) }
        let arch = s.1 - top, dip = bottom - l.1
        var p = Path()
        p.move(to: pt(0, top))
        p.addCurve(to: pt(s.0, s.1), control1: pt(s.0 * 0.6, top), control2: pt(s.0, s.1 - arch * 0.5))
        p.addLine(to: pt(w.0, w.1))
        p.addCurve(to: pt(l.0, l.1), control1: pt(w.0 + 0.01, w.1 + 0.14), control2: pt(l.0, l.1 - 0.14))
        p.addCurve(to: pt(0, bottom), control1: pt(l.0, l.1 + dip * 0.6), control2: pt(l.0 * 0.6, bottom))
        p.addCurve(to: pt(-l.0, l.1), control1: pt(-l.0 * 0.6, bottom), control2: pt(-l.0, l.1 + dip * 0.6))
        p.addCurve(to: pt(-w.0, w.1), control1: pt(-l.0, l.1 - 0.14), control2: pt(-w.0 - 0.01, w.1 + 0.14))
        p.addLine(to: pt(-s.0, s.1))
        p.addCurve(to: pt(0, top), control1: pt(-s.0, s.1 - arch * 0.5), control2: pt(-s.0 * 0.6, top))
        p.closeSubpath()
        return p
    }
}

struct ShooterTarget: Identifiable {
    let id = UUID()
    var spot: CGPoint
    var heading = Double.random(in: 0..<(2 * .pi))
    var wash = 0.0   // 맞힌 정도 0~1
}

@MainActor
final class ShooterGame: ObservableObject {
    enum Phase { case ready, play, clear, over }

    @Published private(set) var phase: Phase = .ready
    @Published private(set) var stage = 1
    @Published private(set) var targets: [ShooterTarget] = []
    @Published private(set) var left = 1.0                 // 남은 시간(초)
    @Published private(set) var spill = 0.0                // 0~1
    @Published private(set) var land = CGPoint.zero        // 줄기가 실제로 닿는 곳
    @Published private(set) var drops: [CGPoint] = []
    @Published private(set) var newBest = false
    @Published private(set) var rushed = false             // 나한테 튀어서 끝남
    @Published private(set) var rushWarning = false        // 곧 튈 만큼 빠름
    @Published private(set) var selfDrops: [SelfDrop] = [] // 화면(나)에 튄 방울. 위치는 화면 비율 0~1

    struct SelfDrop { let x, y, size: Double }

    private var aim = CGPoint.zero
    private var clock = 0.0
    private var pause = 0.0
    private var sinceDrop = 0.0
    private var moved = 0.0      // 이번 프레임에 손으로 움직인 거리
    private var rush = 0.0       // 손 속도 (0.12초쯤 부드럽게 한 값, 1초에 화면 절반 = 1)
    private var warnLeft = 0.0
    private var link: CADisplayLink?
    private var lastTime: CFTimeInterval?
    private let tick = UIImpactFeedbackGenerator(style: .light)
    private let hit = UIImpactFeedbackGenerator(style: .heavy)

    // MARK: 단계별 난이도

    private var level: Double { Double(stage - 1) }
    var count: Int { min(6, stage) }
    var total: Double { max(9, 5 + 1.7 * Double(count) - 0.1 * level) }
    var radius: Double { max(0.095, 0.16 - 0.009 * level) }
    private var speed: Double { min(0.6, 0.07 * level) }
    private var sway: Double { min(0.2, 0.03 + 0.018 * level) }
    /// 손 속도가 이걸 넘으면 나한테 튐
    private var rushLimit: Double { max(2.2, 3.0 - 0.08 * level) }
    /// 줄기 세기: 3단계부터 마지막 4초에 1 → 0.4
    var power: Double { phase == .play && stage >= 3 ? min(1, 0.4 + 0.6 * left / 4) : 1 }

    var cleared: Int { phase == .clear ? stage : stage - 1 }
    var spilled: Bool { spill >= 1 }

    func start() {
        stage = 1; spill = 0; drops = []; newBest = false; rushed = false; selfDrops = []
        aim = .zero; land = .zero; clock = 0
        beginStage()
        lastTime = nil
        link?.invalidate()
        let l = CADisplayLink(target: LinkTarget(self), selector: #selector(LinkTarget.fire(_:)))
        l.add(to: .main, forMode: .common)
        link = l
    }

    /// 화면을 떠나면 하던 판을 멈춤
    func stop() {
        link?.invalidate()
        link = nil
        if phase != .over { phase = .ready; stage = 1; targets = []; drops = [] }
    }

    func move(dx: Double, dy: Double) {
        guard phase == .play else { return }
        let from = aim
        defer { moved += hypot(aim.x - from.x, aim.y - from.y) }
        aim.x = min(0.98, max(-0.98, aim.x + dx))
        aim.y = min(1.1, max(-1.5, aim.y + dy))
    }

    private func beginStage() {
        phase = .play
        left = total
        moved = 0; rush = 0; warnLeft = 0; rushWarning = false
        targets = []
        for _ in 0..<count { targets.append(ShooterTarget(spot: freeSpot())) }
    }

    /// 줄기와 다른 파리에서 떨어진 빈자리
    private func freeSpot() -> CGPoint {
        var p = CGPoint.zero
        for _ in 0..<200 {
            p = CGPoint(x: .random(in: -0.4...0.4), y: .random(in: -0.72...0.5))
            if inside(p), hypot(p.x - land.x, p.y - land.y) > 0.25,
               targets.allSatisfy({ hypot(p.x - $0.spot.x, p.y - $0.spot.y) > 0.22 }) { return p }
        }
        return inside(p) ? p : CGPoint(x: 0, y: -0.3)
    }

    private func inside(_ p: CGPoint) -> Bool { Urinal.room.contains(p) }

    fileprivate func frame(_ now: CFTimeInterval) {
        defer { lastTime = now }
        guard let last = lastTime else { return }
        step(min(0.05, now - last), real: max(0.004, now - last))
    }

    private func step(_ dt: Double, real: Double) {
        if phase == .clear {
            pause -= dt
            if pause <= 0 { stage += 1; beginStage() }
            return
        }
        guard phase == .play else { return }
        left = max(0, left - dt)
        clock += dt

        #if DEBUG
        autoPlay(dt)
        #endif

        if checkRush(real) { return }

        // 줄기: 손을 조금 늦게 따라오고, 저절로 흔들리고, 약해지면 처짐
        let goalX = aim.x + sway * (sin(clock * 2.3) + 0.5 * sin(clock * 5.1 + 1))
        let goalY = aim.y + sway * (sin(clock * 1.9) + 0.5 * sin(clock * 4.3)) + (1 - power) * 0.7
        let k = 1 - exp(-dt * 12)
        land = CGPoint(x: land.x + (goalX - land.x) * k, y: land.y + (goalY - land.y) * k)

        for i in targets.indices {
            var t = targets[i]
            t.heading += .random(in: -5...5) * dt
            let next = CGPoint(x: t.spot.x + cos(t.heading) * speed * dt, y: t.spot.y + sin(t.heading) * speed * dt)
            if inside(next) { t.spot = next } else { t.heading = atan2(-t.spot.y, -t.spot.x) + .random(in: -0.6...0.6) }
            let on = hypot(land.x - t.spot.x, land.y - t.spot.y) < radius
            t.wash = on ? t.wash + dt / 0.45 : max(0, t.wash - dt * 0.5)
            targets[i] = t
        }
        let before = targets.count
        targets.removeAll { $0.wash >= 1 }
        if targets.count < before { hit.impactOccurred() }

        let outside = !Urinal.body.contains(land)
        if outside || !Urinal.hole.contains(land) {
            spill = min(1, spill + dt / (outside ? 3 : 8))
            sinceDrop += dt
            if sinceDrop > 0.12 {
                sinceDrop = 0
                tick.impactOccurred()
                drops.append(CGPoint(x: land.x + .random(in: -0.07...0.07), y: land.y + .random(in: -0.07...0.07)))
            }
        }

        if spilled { finish() } else if targets.isEmpty { clearStage() } else if left <= 0 { finish() }
    }

    /// 손이 너무 빠르면 나한테 튀어서 끝 (true). 한계의 70%부터 미리 알려 줌
    private func checkRush(_ dt: Double) -> Bool {
        rush += (moved / dt - rush) * (1 - exp(-dt / 0.12))
        moved = 0
        if rush > rushLimit {
            rushed = true
            selfDrops = (0..<16).map { _ in SelfDrop(x: .random(in: 0.04...0.96), y: .random(in: 0.04...0.96), size: .random(in: 0.06...0.2)) }
            finish()
            return true
        }
        if rush > rushLimit * 0.7 {
            if warnLeft <= 0 { hit.impactOccurred() }
            warnLeft = 0.7
        } else {
            warnLeft = max(0, warnLeft - dt)
        }
        if rushWarning != (warnLeft > 0) { rushWarning = warnLeft > 0 }
        return false
    }

    private func clearStage() {
        #if DEBUG
        print("SHOOT clear stage=\(stage) left=\(String(format: "%.1f", left))/\(String(format: "%.1f", total)) spill=\(Int(spill * 100))")
        #endif
        phase = .clear
        pause = 1.1
        spill *= 0.5   // 다음 단계 전에 반쯤 닦아 줌
        drops = Array(drops.suffix(drops.count / 2))
        if stage > UserDefaults.standard.integer(forKey: "shooterBest") {
            UserDefaults.standard.set(stage, forKey: "shooterBest")
            newBest = true
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func finish() {
        link?.invalidate()
        link = nil
        phase = .over
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        #if DEBUG
        print("SHOOT over stage=\(stage) remain=\(targets.count) spill=\(Int(spill * 100)) rushed=\(rushed)")
        #endif
    }

    #if DEBUG
    /// 시험용: -autoPlay 1 이면 가까운 파리를 따라가고, 2 면 밖으로 흘리고, 3 이면 가만히 있고,
    /// 4 면 -autoSpeed 속도로 좌우로 흔듦
    private func autoPlay(_ dt: Double) {
        switch UserDefaults.standard.integer(forKey: "autoPlay") {
        case 1:
            guard let t = targets.min(by: { hypot($0.spot.x - land.x, $0.spot.y - land.y) < hypot($1.spot.x - land.x, $1.spot.y - land.y) }) else { return }
            let dx = t.spot.x - land.x, dy = t.spot.y - land.y, far = hypot(dx, dy)
            let go = min(1.6, far * 4) * dt / max(far, 0.001)
            move(dx: dx * go, dy: dy * go)
        case 2: move(dx: dt, dy: 0)
        case 4: move(dx: UserDefaults.standard.double(forKey: "autoSpeed") * dt * (Int(clock / 0.2) % 2 == 0 ? 1 : -1), dy: 0)
        default: break
        }
    }
    #endif
}

/// CADisplayLink가 게임을 붙잡고 있지 않게 사이에 둠
private final class LinkTarget: NSObject {
    weak var game: ShooterGame?
    init(_ game: ShooterGame) { self.game = game }
    @MainActor @objc func fire(_ link: CADisplayLink) {
        guard let game else { link.invalidate(); return }
        game.frame(link.timestamp)
    }
}

struct ShooterGameView: View {
    @StateObject private var game = ShooterGame()
    @AppStorage("shooterBest") private var best = 0
    @Environment(\.scenePhase) private var scene
    @State private var lastDrag: CGSize = .zero

    var body: some View {
        VStack(spacing: 12) {
            GameHeader(title: "명사수", score: game.phase == .ready ? "최고 \(best)단계" : "\(game.stage)단계 · 최고 \(best)단계")
            top.frame(height: 72)
            field.frame(minHeight: 220, maxHeight: 460)
            footer.frame(minHeight: 96)
        }
        .padding([.horizontal, .bottom])
        .onAppear {
            #if DEBUG
            if UserDefaults.standard.integer(forKey: "autoPlay") > 0 { game.start() }
            #endif
        }
        .onDisappear { game.stop() }
        .onChange(of: scene) { _, new in if new != .active { game.stop() } }
    }

    @ViewBuilder private var top: some View {
        switch game.phase {
        case .ready: GameBanner(kind: .info, title: "시간 안에 파리 다 맞히기", sub: "화면을 끌어 움직이되, 급하면 나한테 튀어요")
        case .play:
            VStack(spacing: 10) {
                gauge("남은 양", game.left / game.total, .yellow)
                gauge("튐", game.spill, .red)
            }
            .frame(maxHeight: .infinity)
        case .clear: GameBanner(kind: .safe)
        case .over: GameBanner(kind: .warning)
        }
    }

    private func gauge(_ name: String, _ value: Double, _ color: Color) -> some View {
        HStack(spacing: 10) {
            Text(name).font(.callout.bold()).frame(width: 58, alignment: .leading)
            GeometryReader { g in
                Capsule().fill(.white.opacity(0.12))
                Capsule().fill(color).frame(width: g.size.width * value)
            }
            .frame(height: 14)
        }
    }

    private var field: some View {
        GeometryReader { g in
            // 낮은 화면에서도 소변기가 다 들어오게
            let unit = min(g.size.width / 2, g.size.height / 2.5)
            Canvas { c, s in draw(&c, s, unit) }
                .background(Color(red: 0.62, green: 0.70, blue: 0.76))
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .contentShape(Rectangle())
                // 손가락이 파리를 가리지 않게, 누른 자리가 아니라 끈 만큼 움직임
                .gesture(DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        game.move(dx: (v.translation.width - lastDrag.width) / unit,
                                  dy: (v.translation.height - lastDrag.height) / unit)
                        lastDrag = v.translation
                    }
                    .onEnded { _ in lastDrag = .zero })
                .accessibilityLabel("소변기")
        }
    }

    private func draw(_ c: inout GraphicsContext, _ s: CGSize, _ u: CGFloat) {
        let mid = CGPoint(x: s.width / 2, y: s.height / 2 + 0.04 * u)
        func at(_ p: CGPoint) -> CGPoint { CGPoint(x: mid.x + p.x * u, y: mid.y + p.y * u) }
        func box(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double) -> Path {
            Path(roundedRect: CGRect(x: mid.x + x * u, y: mid.y + y * u, width: w * u, height: h * u), cornerRadius: r * u)
        }
        // 벽 타일
        var tiles = Path()
        for x in stride(from: mid.x.truncatingRemainder(dividingBy: 56), to: s.width, by: 56) {
            tiles.move(to: CGPoint(x: x, y: 0)); tiles.addLine(to: CGPoint(x: x, y: s.height))
        }
        for y in stride(from: mid.y.truncatingRemainder(dividingBy: 56), to: s.height, by: 56) {
            tiles.move(to: CGPoint(x: 0, y: y)); tiles.addLine(to: CGPoint(x: s.width, y: y))
        }
        c.stroke(tiles, with: .color(.white.opacity(0.35)), lineWidth: 2)

        // 양옆 칸막이
        let board = Color(red: 0.50, green: 0.65, blue: 0.79)
        for x in [-1.3, 0.9] {
            let b = box(x, -1.05, 0.4, 2.0, 0.06)
            c.fill(b, with: .color(board)); c.stroke(b, with: .color(ink), lineWidth: 4)
        }

        // 물 내리는 관과 손잡이
        let steel = Color(white: 0.78)
        let toScreen = CGAffineTransform(a: u, b: 0, c: 0, d: u, tx: mid.x, ty: mid.y)
        for part in [box(-0.05, -1.6, 0.10, 0.7, 0), box(0, -1.17, 0.24, 0.07, 0.035), box(-0.10, -1.20, 0.20, 0.13, 0.04)] {
            c.fill(part, with: .color(steel)); c.stroke(part, with: .color(ink), lineWidth: 3)
        }

        // 소변기: 받침 아래 몸통 → 몸 → 구멍 → 배수구
        let chin = Urinal.chin.applying(toScreen), outer = Urinal.body.applying(toScreen), hole = Urinal.hole.applying(toScreen)
        c.fill(chin, with: .color(Color(red: 0.80, green: 0.85, blue: 0.89))); c.stroke(chin, with: .color(ink), lineWidth: 4)
        c.fill(outer, with: .color(.white)); c.stroke(outer, with: .color(ink), lineWidth: 4)
        c.fill(hole, with: .linearGradient(Gradient(colors: [Color(red: 0.66, green: 0.74, blue: 0.81), Color(red: 0.90, green: 0.94, blue: 0.97)]),
                                           startPoint: at(CGPoint(x: 0, y: -0.86)), endPoint: at(CGPoint(x: 0, y: 0.5))))
        c.stroke(hole, with: .color(ink), lineWidth: 3)
        let drain = Path(ellipseIn: CGRect(x: mid.x - 0.15 * u, y: mid.y + 0.48 * u, width: 0.30 * u, height: 0.11 * u))
        c.fill(drain, with: .color(steel)); c.stroke(drain, with: .color(ink), lineWidth: 2.5)
        for x in [-0.07, 0, 0.07] {
            c.fill(Path(ellipseIn: CGRect(x: mid.x + (x - 0.016) * u, y: mid.y + 0.519 * u, width: 0.032 * u, height: 0.032 * u)), with: .color(ink))
        }

        let yellow = Color(red: 1.0, green: 0.84, blue: 0.20)
        for d in game.drops {
            let p = at(d)
            let dot = Path(ellipseIn: CGRect(x: p.x - 6, y: p.y - 5, width: 12, height: 10))
            c.fill(dot, with: .color(yellow)); c.stroke(dot, with: .color(ink.opacity(0.5)), lineWidth: 1.5)
        }

        // 파리 + 맞힌 정도 (시작 전엔 한 마리만 보여 줌)
        let shown = game.phase == .ready ? [ShooterTarget(spot: CGPoint(x: 0, y: -0.2))] : game.targets
        for t in shown {
            let p = at(t.spot)
            c.draw(Text("🪰").font(.system(size: game.radius * 1.35 * u)), at: p)
            if t.wash > 0 {
                var ring = Path()
                ring.addArc(center: p, radius: (game.radius + 0.02) * u, startAngle: .degrees(-90), endAngle: .degrees(-90 + 360 * t.wash), clockwise: false)
                c.stroke(ring, with: .color(.green), style: StrokeStyle(lineWidth: 6, lineCap: .round))
            }
        }

        // 나한테 튄 방울: 화면에 크게 붙음
        for d in game.selfDrops {
            let r = d.size * u
            let dot = Path(ellipseIn: CGRect(x: d.x * s.width - r, y: d.y * s.height - r * 0.9, width: r * 2, height: r * 1.8))
            c.fill(dot, with: .color(yellow.opacity(0.92))); c.stroke(dot, with: .color(ink), lineWidth: 3)
            c.fill(Path(ellipseIn: CGRect(x: d.x * s.width - r * 0.5, y: d.y * s.height - r * 0.55, width: r * 0.45, height: r * 0.35)), with: .color(.white))
        }

        // 줄기: 화면 아래 가운데에서 닿는 곳까지
        guard game.phase == .play else { return }
        let end = at(game.land), from = CGPoint(x: mid.x, y: s.height + 12)
        var stream = Path()
        stream.move(to: from)
        stream.addQuadCurve(to: end, control: CGPoint(x: (from.x + end.x) / 2, y: min(end.y, from.y) - 0.18 * u))
        let width = 4 + 6 * game.power
        c.stroke(stream, with: .color(ink), style: StrokeStyle(lineWidth: width + 5, lineCap: .butt))
        c.stroke(stream, with: .color(yellow), style: StrokeStyle(lineWidth: width, lineCap: .round))
        let splash = Path(ellipseIn: CGRect(x: end.x - 11, y: end.y - 8, width: 22, height: 16))
        c.fill(splash, with: .color(yellow)); c.stroke(splash, with: .color(.white), lineWidth: 3)
        if game.rushWarning {
            for (x, y, r) in [(-0.16, 0.04, 6.0), (-0.10, -0.12, 8), (0.02, -0.18, 6), (0.12, -0.10, 9), (0.17, 0.05, 6)] {
                let dot = Path(ellipseIn: CGRect(x: end.x + x * u - r, y: end.y + y * u - r, width: r * 2, height: r * 2))
                c.fill(dot, with: .color(yellow)); c.stroke(dot, with: .color(ink), lineWidth: 2)
            }
        }
    }

    @ViewBuilder private var footer: some View {
        switch game.phase {
        case .ready:
            GameButton(title: "시작") { game.start() }
        case .play:
            let weak = game.power < 1 || game.rushWarning
            Text(game.rushWarning ? "천천히! 나한테 튀어요!" : weak ? "줄기가 약해져요. 위로 올리세요!" : "파리 \(game.targets.count)마리 남았어요.\n밖으로 튀어서 빨간 줄이 다 차면 끝나요.")
                .font(weak ? .headline : .footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(weak ? .primary : .secondary)
        case .clear:
            Text("다음은 \(game.stage + 1)단계").font(.headline)
        case .over:
            VStack(spacing: 8) {
                Text(game.rushed ? "너무 급해서 나한테 튀었습니다." : game.spilled ? "밖으로 다 튀었습니다." : "파리 \(game.targets.count)마리를 놓쳤습니다.").font(.headline)
                Text(game.newBest ? "\(game.cleared)단계 통과, 내 최고 기록입니다." : (game.cleared > 0 ? "\(game.cleared)단계 통과 · " : "") + "최고 기록은 \(best)단계.")
                    .font(.callout).foregroundStyle(.secondary)
                GameButton(title: "다시 하기") { game.start() }
            }
        }
    }
}
