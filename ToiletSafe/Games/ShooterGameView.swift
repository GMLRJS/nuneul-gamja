import SwiftUI

struct ShooterGameView: View {
    @StateObject private var game = ShooterGame()
    @AppStorage(MiniGame.shooter.bestKey) private var best = 0
    @Environment(\.scenePhase) private var scenePhase
    @State private var lastDrag: CGSize = .zero

    var body: some View {
        VStack(spacing: 12) {
            GameHeader(title: "명사수",
                       score: game.phase == .ready ? "최고 \(best)단계" : "\(game.stage.number)단계 · 최고 \(best)단계")
            status.frame(height: 72)
            field.frame(minHeight: 220, maxHeight: 460)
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

    // MARK: - 위쪽

    @ViewBuilder private var status: some View {
        switch game.phase {
        case .ready:
            GameBanner(kind: .guide(title: "시간 안에 파리 다 맞히기", detail: "화면을 끌어 움직이되, 급하면 나한테 튀어요"))
        case .play:
            VStack(spacing: 10) {
                gauge("남은 양", game.secondsLeft / game.stage.seconds, .yellow)
                gauge("튐", game.spill, .red)
            }
            .frame(maxHeight: .infinity)
        case .clear:
            GameBanner(kind: .safe)
        case .over:
            GameBanner(kind: .warning)
        }
    }

    private func gauge(_ name: String, _ value: Double, _ color: Color) -> some View {
        HStack(spacing: 10) {
            Text(name).font(.callout.bold()).frame(width: 58, alignment: .leading)
            GeometryReader { proxy in
                Capsule().fill(.white.opacity(0.12))
                Capsule().fill(color).frame(width: proxy.size.width * value)
            }
            .frame(height: 14)
        }
    }

    // MARK: - 소변기

    private var field: some View {
        GeometryReader { proxy in
            // 낮은 화면에서도 소변기가 다 들어오게 세로도 본다.
            let unit = min(proxy.size.width / 2, proxy.size.height / 2.5)
            Canvas { context, size in
                ShooterScene(context: context, size: size, unit: unit, game: game).draw()
            }
            .background(Color(red: 0.62, green: 0.70, blue: 0.76))
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .contentShape(Rectangle())
            .gesture(aiming(unit: unit))
            .accessibilityLabel("소변기")
        }
    }

    /// 손가락이 파리를 가리지 않게, 누른 자리가 아니라 끈 만큼 움직인다.
    private func aiming(unit: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { drag in
                game.moveAim(dx: (drag.translation.width - lastDrag.width) / unit,
                             dy: (drag.translation.height - lastDrag.height) / unit)
                lastDrag = drag.translation
            }
            .onEnded { _ in lastDrag = .zero }
    }

    // MARK: - 아래쪽

    @ViewBuilder private var footer: some View {
        switch game.phase {
        case .ready:
            GameButton(title: "시작") { game.start() }
        case .play:
            if game.isRushWarning {
                Text("천천히! 나한테 튀어요!").font(.headline)
            } else if game.power < 1 {
                Text("줄기가 약해져요. 위로 올리세요!").font(.headline)
            } else {
                Text("파리 \(game.flies.count)마리 남았어요.\n밖으로 튀어서 빨간 줄이 다 차면 끝나요.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
            }
        case .clear:
            Text("다음은 \(game.stage.number + 1)단계").font(.headline)
        case .over:
            GameResult(title: resultTitle, record: resultRecord, restart: { game.start() })
        }
    }

    private var resultTitle: String {
        if game.didRush { return "너무 급해서 나한테 튀었습니다." }
        if game.isSpillFull { return "밖으로 다 튀었습니다." }
        return "파리 \(game.flies.count)마리를 놓쳤습니다."
    }

    private var resultRecord: String {
        let cleared = game.clearedStages
        if game.isNewBest { return "\(cleared)단계 통과, 내 최고 기록입니다." }
        let progress = cleared > 0 ? "\(cleared)단계 통과 · " : ""
        return progress + "최고 기록은 \(best)단계."
    }
}
