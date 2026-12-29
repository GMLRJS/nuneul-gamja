import SwiftUI

/// 명사수: 화면을 끌어 줄기를 움직여 소변기 안 파리를 시간 안에 다 맞히면 다음 단계로 간다.
///
/// 소변기 밖으로 튀면 `spill`이 차고, 다 차면 끝난다. 손을 너무 빨리 움직이면 나한테 튀어서 바로 끝난다.
/// 좌표는 `Urinal`과 같다.
@MainActor
final class ShooterGame: ObservableObject {
    enum Phase {
        case ready, play, clear, over
    }

    struct Fly {
        var position: CGPoint
        /// 날아가는 방향(라디안)
        var heading = Double.random(in: 0..<(2 * .pi))
        /// 맞힌 정도. 1이 되면 사라진다.
        var washed = 0.0
    }

    /// 화면, 곧 나한테 튄 방울. 위치는 화면 비율 0~1
    struct SelfDrop {
        let x, y, size: Double
    }

    @Published private(set) var phase: Phase = .ready
    @Published private(set) var stage = ShooterStage(number: 1)
    @Published private(set) var flies: [Fly] = []
    @Published private(set) var secondsLeft = 1.0
    /// 밖으로 튄 정도 0~1
    @Published private(set) var spill = 0.0
    /// 줄기가 실제로 닿는 곳
    @Published private(set) var landing = CGPoint.zero
    @Published private(set) var drops: [CGPoint] = []
    @Published private(set) var selfDrops: [SelfDrop] = []
    /// 손이 곧 튈 만큼 빠름
    @Published private(set) var isRushWarning = false
    /// 나한테 튀어서 끝났는지
    @Published private(set) var didRush = false
    @Published private(set) var isNewBest = false

    /// 손으로 겨눈 곳. 줄기는 여기를 조금 늦게 따라온다.
    private var aim = CGPoint.zero
    private var playedSeconds = 0.0
    private var clearPause = 0.0
    private var secondsSinceDrop = 0.0
    /// 이번 프레임에 손으로 움직인 거리
    private var movedDistance = 0.0
    /// 부드럽게 한 손 속도. 1초에 화면 절반을 가면 1
    private var handSpeed = 0.0
    private var warningSecondsLeft = 0.0

    private var displayLink: CADisplayLink?
    private var lastFrame: CFTimeInterval?
    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)

    var power: Double { phase == .play ? stage.power(secondsLeft: secondsLeft) : 1 }
    var clearedStages: Int { phase == .clear ? stage.number : stage.number - 1 }
    var isSpillFull: Bool { spill >= 1 }

    // MARK: - 시작과 정지

    func start() {
        spill = 0
        drops = []
        selfDrops = []
        didRush = false
        isNewBest = false
        aim = .zero
        landing = .zero
        playedSeconds = 0
        begin(ShooterStage(number: 1))

        lastFrame = nil
        displayLink?.invalidate()
        let link = CADisplayLink(target: DisplayLinkTarget(self), selector: #selector(DisplayLinkTarget.fire(_:)))
        link.add(to: .main, forMode: .common)
        displayLink = link
    }

    /// 화면을 떠나면 하던 판을 멈춘다.
    func stop() {
        stopDisplayLink()
        guard phase != .over else { return }
        phase = .ready
        stage = ShooterStage(number: 1)
        flies = []
        drops = []
    }

    func moveAim(dx: Double, dy: Double) {
        guard phase == .play else { return }
        let old = aim
        aim.x = min(0.98, max(-0.98, aim.x + dx))
        aim.y = min(1.1, max(-1.5, aim.y + dy))
        movedDistance += aim.distance(to: old)
    }

    private func stopDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
    }

    // MARK: - 단계

    private func begin(_ stage: ShooterStage) {
        self.stage = stage
        phase = .play
        secondsLeft = stage.seconds
        movedDistance = 0
        handSpeed = 0
        warningSecondsLeft = 0
        isRushWarning = false
        flies = []
        for _ in 0..<stage.flyCount { flies.append(Fly(position: emptySpot())) }
    }

    /// 줄기와 다른 파리에서 떨어진 자리
    private func emptySpot() -> CGPoint {
        var spot = CGPoint.zero
        for _ in 0..<200 {
            spot = CGPoint(x: .random(in: -0.4...0.4), y: .random(in: -0.72...0.5))
            if Urinal.flyArea.contains(spot),
               spot.distance(to: landing) > 0.25,
               flies.allSatisfy({ spot.distance(to: $0.position) > 0.22 }) {
                return spot
            }
        }
        // 빈자리가 없으면 다른 파리와 겹치더라도 소변기 안에는 둔다.
        return Urinal.flyArea.contains(spot) ? spot : CGPoint(x: 0, y: -0.3)
    }

    private func clearStage() {
        log("clear")
        phase = .clear
        clearPause = 1.1
        // 다음 단계 전에 반쯤 닦아 준다.
        spill *= 0.5
        drops = Array(drops.suffix(drops.count / 2))
        if MiniGame.shooter.saveIfBest(stage.number) { isNewBest = true }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func finish() {
        stopDisplayLink()
        phase = .over
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        log("over")
    }

    // MARK: - 프레임마다

    fileprivate func frame(at time: CFTimeInterval) {
        defer { lastFrame = time }
        guard let lastFrame else { return }
        let elapsed = time - lastFrame
        // 화면이 잠깐 멈췄다 이어져도 줄기와 파리가 건너뛰지 않게 한 번에 0.05초까지만 진행한다.
        advance(min(0.05, elapsed), elapsed: elapsed)
    }

    private func advance(_ dt: Double, elapsed: Double) {
        switch phase {
        case .clear:
            clearPause -= dt
            if clearPause <= 0 { begin(ShooterStage(number: stage.number + 1)) }
        case .play:
            secondsLeft = max(0, secondsLeft - dt)
            playedSeconds += dt
            autoPlay(dt)

            measureHandSpeed(over: max(0.004, elapsed))
            if handSpeed > stage.rushLimit {
                splashMyself()
                return
            }
            warnIfRushing(over: max(0.004, elapsed))
            moveStream(dt)
            moveFlies(dt)
            addSpill(dt)

            if isSpillFull {
                finish()
            } else if flies.isEmpty {
                clearStage()
            } else if secondsLeft <= 0 {
                finish()
            }
        case .ready, .over:
            break
        }
    }

    /// 손끝이 한 번 튄 것만으로 끝나지 않게 0.12초쯤 부드럽게 한 속도를 쓴다.
    private func measureHandSpeed(over elapsed: Double) {
        handSpeed += (movedDistance / elapsed - handSpeed) * (1 - exp(-elapsed / 0.12))
        movedDistance = 0
    }

    private func splashMyself() {
        didRush = true
        selfDrops = (0..<16).map { _ in
            SelfDrop(x: .random(in: 0.04...0.96), y: .random(in: 0.04...0.96), size: .random(in: 0.06...0.2))
        }
        finish()
    }

    /// 한계의 70%부터 미리 알려 준다.
    private func warnIfRushing(over elapsed: Double) {
        if handSpeed > stage.rushLimit * 0.7 {
            if warningSecondsLeft <= 0 { heavyImpact.impactOccurred() }
            warningSecondsLeft = 0.7
        } else {
            warningSecondsLeft = max(0, warningSecondsLeft - elapsed)
        }
        // 값이 같아도 넣으면 화면을 다시 그리므로 바뀔 때만 넣는다.
        let shouldWarn = warningSecondsLeft > 0
        if isRushWarning != shouldWarn { isRushWarning = shouldWarn }
    }

    /// 줄기는 손을 조금 늦게 따라오고, 저절로 흔들리고, 약해지면 아래로 처진다.
    private func moveStream(_ dt: Double) {
        let time = playedSeconds
        let swayX = stage.sway * (sin(time * 2.3) + 0.5 * sin(time * 5.1 + 1))
        let swayY = stage.sway * (sin(time * 1.9) + 0.5 * sin(time * 4.3))
        let droop = (1 - power) * 0.7
        let follow = 1 - exp(-dt * 12)
        landing = CGPoint(x: landing.x + (aim.x + swayX - landing.x) * follow,
                          y: landing.y + (aim.y + swayY + droop - landing.y) * follow)
    }

    private func moveFlies(_ dt: Double) {
        for index in flies.indices { move(&flies[index], dt) }

        let countBefore = flies.count
        flies.removeAll { $0.washed >= 1 }
        if flies.count < countBefore { heavyImpact.impactOccurred() }
    }

    private func move(_ fly: inout Fly, _ dt: Double) {
        fly.heading += .random(in: -5...5) * dt
        let next = CGPoint(x: fly.position.x + cos(fly.heading) * stage.flySpeed * dt,
                           y: fly.position.y + sin(fly.heading) * stage.flySpeed * dt)
        if Urinal.flyArea.contains(next) {
            fly.position = next
        } else {
            // 벽에 닿으면 가운데 쪽으로 돌아선다.
            fly.heading = atan2(-fly.position.y, -fly.position.x) + .random(in: -0.6...0.6)
        }

        let isHit = landing.distance(to: fly.position) < stage.flyRadius
        fly.washed = isHit ? fly.washed + dt / 0.45 : max(0, fly.washed - dt * 0.5)
    }

    /// 소변기 밖은 3초, 테두리는 8초 맞으면 다 찬다.
    private func addSpill(_ dt: Double) {
        guard !Urinal.hole.contains(landing) else { return }
        let isOnRim = Urinal.body.contains(landing)
        spill = min(1, spill + dt / (isOnRim ? 8 : 3))

        secondsSinceDrop += dt
        guard secondsSinceDrop > 0.12 else { return }
        secondsSinceDrop = 0
        lightImpact.impactOccurred()
        drops.append(CGPoint(x: landing.x + .random(in: -0.07...0.07), y: landing.y + .random(in: -0.07...0.07)))
    }

    // MARK: - 시험용

    /// `-autoPlay 1` 가까운 파리를 따라간다. `2` 밖으로 흘린다. `3` 가만히 있는다.
    /// `4` `-autoSpeed` 속도로 좌우로 흔든다.
    private func autoPlay(_ dt: Double) {
        switch LaunchOptions.autoPlay {
        case 1:
            let nearest = flies.min { landing.distance(to: $0.position) < landing.distance(to: $1.position) }
            guard let target = nearest?.position else { return }
            let distance = landing.distance(to: target)
            let ratio = min(1.6, distance * 4) * dt / max(distance, 0.001)
            moveAim(dx: (target.x - landing.x) * ratio, dy: (target.y - landing.y) * ratio)
        case 2:
            moveAim(dx: dt, dy: 0)
        case 4:
            let direction: Double = Int(playedSeconds / 0.2).isMultiple(of: 2) ? 1 : -1
            moveAim(dx: LaunchOptions.autoSpeed * dt * direction, dy: 0)
        default:
            break
        }
    }

    private func log(_ event: String) {
        guard LaunchOptions.autoPlay > 0 else { return }
        print("SHOOT \(event) stage=\(stage.number)",
              String(format: "left=%.1f/%.1f", secondsLeft, stage.seconds),
              "flies=\(flies.count) spill=\(Int(spill * 100)) rushed=\(didRush)")
    }
}

/// CADisplayLink는 target을 붙잡고 있어서, 게임이 사라질 수 있게 사이에 둔다.
private final class DisplayLinkTarget: NSObject {
    private weak var game: ShooterGame?

    init(_ game: ShooterGame) {
        self.game = game
    }

    @MainActor @objc func fire(_ link: CADisplayLink) {
        guard let game else {
            link.invalidate()
            return
        }
        game.frame(at: link.timestamp)
    }
}

private extension CGPoint {
    func distance(to other: CGPoint) -> Double {
        hypot(x - other.x, y - other.y)
    }
}
