import AudioToolbox
import SwiftUI

// 노크 대답: 밖에서 두드린 박자를 문을 두드려 그대로 따라 한다. 박자가 틀리거나 늦으면 문이 열려서 끝.
// 판이 갈수록 노크 수가 늘고 빨라진다.

@MainActor
final class KnockGame: ObservableObject {
    enum Phase { case ready, listen, answer, good, over }

    @Published private(set) var phase: Phase = .ready
    @Published private(set) var score = 0
    @Published private(set) var gaps: [Int] = []     // 노크 사이 간격 (1=짧게, 2=길게)
    @Published private(set) var heard = 0
    @Published private(set) var answered = 0
    @Published private(set) var late = false
    @Published private(set) var newBest = false

    private var task: Task<Void, Never>?
    private var lastTap: ContinuousClock.Instant?
    private let clock = ContinuousClock()
    private let outside = UIImpactFeedbackGenerator(style: .heavy)
    private let inside = UIImpactFeedbackGenerator(style: .medium)
    // 시스템 소리로 틀어서 무음 모드에선 안 나고, 켜 둔 물소리도 안 끊김
    private let sound: SystemSoundID = {
        var id: SystemSoundID = 0
        if let url = Bundle.main.url(forResource: "knock", withExtension: "wav") {
            AudioServicesCreateSystemSoundID(url as CFURL, &id)
        }
        return id
    }()

    deinit { AudioServicesDisposeSystemSoundID(sound) }

    var count: Int { gaps.count + 1 }
    private var beat: Double { max(0.25, 0.42 - 0.012 * Double(score)) }
    private var tolerance: Double { beat * 0.45 }

    func start() {
        score = 0
        newBest = false
        playRound()
    }

    /// 화면을 떠나면 하던 판을 멈춤 (다른 탭에서 노크가 울리지 않게)
    func stop() {
        task?.cancel()
        if phase != .over { phase = .ready }
    }

    private func playRound() {
        let n = min(8, 3 + score / 3)
        gaps = (1..<n).map { _ in Int.random(in: 1...2) }
        // 처음 몇 판 뒤로는 간격이 전부 같은 박자는 안 나오게
        if score >= 2, Set(gaps).count == 1, let i = gaps.indices.randomElement() { gaps[i] = 3 - gaps[i] }
        heard = 0
        answered = 0
        lastTap = nil
        phase = .listen
        task?.cancel()
        task = Task {
            var at = clock.now + .seconds(0.8)
            for i in 0..<count {
                if i > 0 { at += .seconds(Double(gaps[i - 1]) * beat) }
                guard await wait(until: at) else { return }
                heard = i + 1
                outside.impactOccurred()
                AudioServicesPlaySystemSound(sound)
            }
            guard await wait(until: at + .seconds(0.25)) else { return }
            phase = .answer
            #if DEBUG
            autoPlay()
            #endif
            await failIfLate(after: 2.5)
        }
    }

    func tap() {
        guard phase == .answer else { return }
        let now = clock.now
        inside.impactOccurred()
        AudioServicesPlaySystemSound(sound)
        if let last = lastTap {
            let want = Double(gaps[answered - 1]) * beat
            let took = last.duration(to: now) / .seconds(1)
            if abs(took - want) > tolerance { answered += 1; fail(late: took > want); return }
        }
        lastTap = now
        answered += 1
        task?.cancel()
        if answered == count {
            succeed()
        } else {
            let limit = Double(gaps[answered - 1]) * beat + tolerance + 0.03
            task = Task { await failIfLate(after: limit) }
        }
    }

    private func succeed() {
        phase = .good
        score += 1
        if score > UserDefaults.standard.integer(forKey: "knockBest") {
            UserDefaults.standard.set(score, forKey: "knockBest")
            newBest = true
        }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        task = Task {
            guard await wait(until: clock.now + .seconds(0.9)) else { return }
            playRound()
        }
    }

    private func fail(late: Bool) {
        task?.cancel()
        self.late = late
        phase = .over
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    private func failIfLate(after seconds: Double) async {
        guard await wait(until: clock.now + .seconds(seconds)), phase == .answer else { return }
        fail(late: true)
    }

    /// 중간에 취소되면 false
    private func wait(until t: ContinuousClock.Instant) async -> Bool {
        try? await Task.sleep(until: t, tolerance: .zero, clock: clock)
        return !Task.isCancelled
    }

    #if DEBUG
    /// 시험용: -autoPlay N 이면 N번 맞게 대답하고 그다음은 틀림
    private func autoPlay() {
        let n = UserDefaults.standard.integer(forKey: "autoPlay")
        guard n > 0 else { return }
        let wrong = score >= n
        let plan = gaps.map { Double(wrong ? 3 - $0 : $0) * beat }
        Task {
            var at = clock.now + .seconds(0.4)
            tapLater: for i in 0...plan.count {
                if i > 0 { at += .seconds(plan[i - 1]) }
                guard await wait(until: at), phase == .answer else { break tapLater }
                tap()
            }
            print("KNOCK score=\(score) phase=\(phase) late=\(late)")
        }
    }
    #endif
}

struct KnockGameView: View {
    @StateObject private var game = KnockGame()
    @AppStorage("knockBest") private var best = 0
    @Environment(\.scenePhase) private var scene
    @State private var pressed = false

    var body: some View {
        VStack(spacing: 14) {
            GameHeader(title: "노크 대답", score: "대답 \(game.score)번 · 최고 \(best)번")
            banner.frame(height: 84)
            dots.frame(height: 26)
            door.frame(minHeight: 170, maxHeight: 380)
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

    @ViewBuilder private var banner: some View {
        switch game.phase {
        case .ready: GameBanner(kind: .info, title: "누가 노크하면", sub: "문을 두드려 같은 박자로 대답하세요")
        case .listen: GameBanner(kind: .info, title: "밖에서 노크 중", sub: "박자를 잘 들으세요")
        case .answer: GameBanner(kind: .info, title: "지금 대답하세요!", sub: "문을 같은 박자로 두드리세요")
        case .good: GameBanner(kind: .safe)
        case .over: GameBanner(kind: .warning)
        }
    }

    /// 박자 표시: 점 사이가 멀면 길게 쉬는 것
    private var dots: some View {
        HStack(spacing: 0) {
            if game.phase != .ready {
                ForEach(0..<game.count, id: \.self) { i in
                    if i > 0 { Color.clear.frame(width: game.gaps[i - 1] == 2 ? 34 : 9, height: 1) }
                    Circle()
                        .fill(i < game.answered ? (game.phase == .over && i == game.answered - 1 ? Color.red : .green)
                              : i < game.heard ? .white : .clear)
                        .frame(width: 16, height: 16)
                }
            }
        }
    }

    private var door: some View {
        GeometryReader { g in
            let h = g.size.height, w = min(g.size.width, h * 0.8)
            let open = game.phase == .over
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color(red: 0.86, green: 0.91, blue: 0.95))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(ink, lineWidth: 4))
                if open {
                    VStack(spacing: 10) {
                        Text("어.. 죄송합니다")
                            .font(.headline).foregroundStyle(ink)
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .background(.white, in: Capsule())
                            .overlay(Capsule().stroke(ink, lineWidth: 2.5))
                        PotatoDrawing().frame(width: h * 0.36, height: h * 0.46)
                    }
                    .offset(x: w * 0.08)
                }
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(red: 0.50, green: 0.65, blue: 0.79))
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(ink, lineWidth: 4))
                    RoundedRectangle(cornerRadius: 5)
                        .fill(open ? .green : .red)
                        .overlay(RoundedRectangle(cornerRadius: 5).stroke(ink, lineWidth: 3))
                        .frame(width: w * 0.17, height: 20)
                        .position(x: w * 0.85, y: h * 0.5)
                    if game.phase == .listen, game.heard > 0 {
                        bubble("똑!", .white, tilt: game.heard.isMultiple(of: 2) ? 9 : -9)
                            .position(x: w * (game.heard.isMultiple(of: 2) ? 0.6 : 0.36), y: h * 0.27)
                            .id("out\(game.heard)")
                    }
                    if game.phase == .answer || game.phase == .good, game.answered > 0 {
                        bubble("똑!", .green, tilt: game.answered.isMultiple(of: 2) ? -9 : 9)
                            .position(x: w * (game.answered.isMultiple(of: 2) ? 0.36 : 0.58), y: h * 0.7)
                    }
                }
                .scaleEffect(pressed && game.phase == .answer ? 0.97 : 1)
                .rotation3DEffect(.degrees(open ? -105 : 0), axis: (x: 0, y: 1, z: 0), anchor: .leading, perspective: 0.45)
                .animation(.easeInOut(duration: 0.4), value: open)
            }
            .frame(width: w, height: h)
            .contentShape(Rectangle())
            // 손가락을 떼는 순간이 아니라 닿는 순간을 노크로 침
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !pressed else { return }
                    pressed = true
                    game.tap()
                }
                .onEnded { _ in pressed = false })
            .accessibilityElement()
            .accessibilityLabel("화장실 문")
            .accessibilityAddTraits(.allowsDirectInteraction)
            .frame(maxWidth: .infinity)
        }
    }

    private func bubble(_ text: String, _ color: Color, tilt: Double) -> some View {
        Text(text)
            .font(.system(size: 40, weight: .black))
            .foregroundStyle(color)
            .shadow(color: ink, radius: 0, x: 2, y: 2)
            .rotationEffect(.degrees(tilt))
    }

    @ViewBuilder private var footer: some View {
        switch game.phase {
        case .ready:
            GameButton(title: "시작") { game.start() }
        case .over:
            VStack(spacing: 8) {
                Text(game.late ? "대답이 늦어서 문이 열렸습니다." : "박자가 빨라서 문이 열렸습니다.").font(.headline)
                Text(game.newBest ? "내 최고 기록입니다." : "최고 기록은 \(best)번.")
                    .font(.callout).foregroundStyle(.secondary)
                GameButton(title: "다시 하기") { game.start() }
            }
        default:
            Text("점 사이가 멀면 조금 길게 쉬어요.\n갈수록 노크가 많아지고 빨라져요.")
                .font(.footnote).multilineTextAlignment(.center).foregroundStyle(.secondary)
        }
    }
}

/// 문 밖에 서 있던 감자 (눈 감음)
struct PotatoDrawing: View {
    var body: some View {
        Canvas { c, s in
            let w = s.width, h = s.height
            let body = Path(ellipseIn: CGRect(x: w * 0.06, y: h * 0.04, width: w * 0.88, height: h * 0.92))
            c.fill(body, with: .color(Color(red: 0.87, green: 0.70, blue: 0.44)))
            c.stroke(body, with: .color(ink), lineWidth: 4)
            var face = Path()
            for x in [0.34, 0.66] {
                face.move(to: CGPoint(x: w * (x - 0.09), y: h * 0.40))
                face.addQuadCurve(to: CGPoint(x: w * (x + 0.09), y: h * 0.40), control: CGPoint(x: w * x, y: h * 0.48))
            }
            c.stroke(face, with: .color(ink), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            c.stroke(Path(ellipseIn: CGRect(x: w * 0.45, y: h * 0.56, width: w * 0.10, height: h * 0.08)),
                     with: .color(ink), lineWidth: 4)
            for p in [(0.22, 0.66), (0.74, 0.74), (0.60, 0.18)] {
                c.fill(Path(ellipseIn: CGRect(x: w * p.0, y: h * p.1, width: 6, height: 5)),
                       with: .color(Color(red: 0.66, green: 0.48, blue: 0.26)))
            }
        }
    }
}
