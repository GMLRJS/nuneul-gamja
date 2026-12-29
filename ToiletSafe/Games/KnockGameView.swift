import SwiftUI

struct KnockGameView: View {
    @StateObject private var game = KnockGame()
    @AppStorage(MiniGame.knock.bestKey) private var best = 0
    @Environment(\.scenePhase) private var scenePhase
    @State private var isPressed = false

    var body: some View {
        VStack(spacing: 14) {
            GameHeader(title: "노크 대답", score: "대답 \(game.score)번 · 최고 \(best)번")
            GameBanner(kind: bannerKind).frame(height: 84)
            rhythmDots.frame(height: 26)
            doorway.frame(minHeight: 170, maxHeight: 380)
            footer.frame(minHeight: 96)
        }
        .padding([.horizontal, .bottom])
        .onAppear {
            if LaunchOptions.autoPlay > 0 { game.start() }
        }
        .onDisappear { game.stop() }
        .onChange(of: scenePhase) { _, new in
            if new != .active { game.stop() }
        }
    }

    private var bannerKind: GameBanner.Kind {
        switch game.phase {
        case .ready: return .guide(title: "누가 노크하면", detail: "문을 두드려 같은 박자로 대답하세요")
        case .listen: return .guide(title: "밖에서 노크 중", detail: "박자를 잘 들으세요")
        case .answer: return .guide(title: "지금 대답하세요!", detail: "문을 같은 박자로 두드리세요")
        case .good: return .safe
        case .over: return .warning
        }
    }

    // MARK: - 박자 점

    /// 점 사이가 멀면 길게 쉬는 것이다.
    private var rhythmDots: some View {
        HStack(spacing: 0) {
            if game.phase != .ready {
                ForEach(0..<game.knockCount, id: \.self) { index in
                    if index > 0 {
                        Color.clear.frame(width: game.gaps[index - 1] == .long ? 34 : 9, height: 1)
                    }
                    Circle()
                        .fill(dotColor(at: index))
                        .frame(width: 16, height: 16)
                }
            }
        }
    }

    private func dotColor(at index: Int) -> Color {
        if index < game.answeredCount {
            let isWrong = game.phase == .over && index == game.answeredCount - 1
            return isWrong ? .red : .green
        }
        return index < game.heardCount ? .white : .clear
    }

    // MARK: - 문

    private var doorway: some View {
        GeometryReader { proxy in
            let height = proxy.size.height
            let width = min(proxy.size.width, height * 0.8)
            let isOpen = game.phase == .over
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.stallInside)
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.ink, lineWidth: 4))
                if isOpen {
                    visitor(height: height).offset(x: width * 0.08)
                }
                door(width: width, height: height)
                    .scaleEffect(isPressed && game.phase == .answer ? 0.97 : 1)
                    .rotation3DEffect(.degrees(isOpen ? -105 : 0),
                                      axis: (x: 0, y: 1, z: 0),
                                      anchor: .leading,
                                      perspective: 0.45)
                    .animation(.easeInOut(duration: 0.4), value: isOpen)
            }
            .frame(width: width, height: height)
            .contentShape(Rectangle())
            .gesture(knock)
            .accessibilityElement()
            .accessibilityLabel("화장실 문")
            .accessibilityAddTraits(.allowsDirectInteraction)
            .frame(maxWidth: .infinity)
        }
    }

    /// 박자를 재야 하므로 손가락을 떼는 순간이 아니라 닿는 순간을 노크로 친다.
    private var knock: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { _ in
                guard !isPressed else { return }
                isPressed = true
                game.tap()
            }
            .onEnded { _ in isPressed = false }
    }

    private func visitor(height: CGFloat) -> some View {
        VStack(spacing: 10) {
            Text("어.. 죄송합니다")
                .font(.headline)
                .foregroundStyle(Color.ink)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(.white, in: Capsule())
                .overlay(Capsule().stroke(Color.ink, lineWidth: 2.5))
            PotatoDrawing().frame(width: height * 0.36, height: height * 0.46)
        }
    }

    private func door(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.stallDoor)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.ink, lineWidth: 4))
            // 잠금 표시. 문이 열리면 초록
            RoundedRectangle(cornerRadius: 5)
                .fill(game.phase == .over ? .green : .red)
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(Color.ink, lineWidth: 3))
                .frame(width: width * 0.17, height: 20)
                .position(x: width * 0.85, y: height * 0.5)

            // 두드릴 때마다 좌우로 번갈아 나온다.
            if game.phase == .listen, game.heardCount > 0 {
                let isEven = game.heardCount.isMultiple(of: 2)
                knockText(color: .white, tilt: isEven ? 9 : -9)
                    .position(x: width * (isEven ? 0.6 : 0.36), y: height * 0.27)
                    .id("out\(game.heardCount)")
            }
            if game.phase == .answer || game.phase == .good, game.answeredCount > 0 {
                let isEven = game.answeredCount.isMultiple(of: 2)
                knockText(color: .green, tilt: isEven ? -9 : 9)
                    .position(x: width * (isEven ? 0.36 : 0.58), y: height * 0.7)
            }
        }
    }

    private func knockText(color: Color, tilt: Double) -> some View {
        Text("똑!")
            .font(.system(size: 40, weight: .black))
            .foregroundStyle(color)
            .shadow(color: .ink, radius: 0, x: 2, y: 2)
            .rotationEffect(.degrees(tilt))
    }

    // MARK: - 아래쪽

    @ViewBuilder private var footer: some View {
        switch game.phase {
        case .ready:
            GameButton(title: "시작") { game.start() }
        case .over:
            GameResult(title: game.wasLate ? "대답이 늦어서 문이 열렸습니다." : "박자가 빨라서 문이 열렸습니다.",
                       record: game.isNewBest ? "내 최고 기록입니다." : "최고 기록은 \(best)번.",
                       restart: { game.start() })
        case .listen, .answer, .good:
            Text("점 사이가 멀면 조금 길게 쉬어요.\n갈수록 노크가 많아지고 빨라져요.")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
    }
}

/// 문 밖에 서 있던, 눈을 감은 감자
private struct PotatoDrawing: View {
    private static let skin = Color(red: 0.87, green: 0.70, blue: 0.44)
    private static let spot = Color(red: 0.66, green: 0.48, blue: 0.26)

    var body: some View {
        Canvas { context, size in
            let width = size.width
            let height = size.height

            let potato = Path(ellipseIn: CGRect(x: width * 0.06, y: height * 0.04,
                                                width: width * 0.88, height: height * 0.92))
            context.fill(potato, with: .color(Self.skin))
            context.stroke(potato, with: .color(.ink), lineWidth: 4)

            var eyes = Path()
            for x in [0.34, 0.66] {
                eyes.move(to: CGPoint(x: width * (x - 0.09), y: height * 0.40))
                eyes.addQuadCurve(to: CGPoint(x: width * (x + 0.09), y: height * 0.40),
                                  control: CGPoint(x: width * x, y: height * 0.48))
            }
            context.stroke(eyes, with: .color(.ink), style: StrokeStyle(lineWidth: 4, lineCap: .round))

            let mouth = Path(ellipseIn: CGRect(x: width * 0.45, y: height * 0.56,
                                               width: width * 0.10, height: height * 0.08))
            context.stroke(mouth, with: .color(.ink), lineWidth: 4)

            for (x, y) in [(0.22, 0.66), (0.74, 0.74), (0.60, 0.18)] {
                let spot = Path(ellipseIn: CGRect(x: width * x, y: height * y, width: 6, height: 5))
                context.fill(spot, with: .color(Self.spot))
            }
        }
    }
}
