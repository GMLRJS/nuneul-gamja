import SwiftUI

struct StallGameView: View {
    @StateObject private var game = StallGame()
    @AppStorage(MiniGame.stall.bestKey) private var best = 0

    var body: some View {
        VStack(spacing: 14) {
            GameHeader(title: "칸 고르기", score: "SAFE \(game.score)칸 · 최고 \(best)칸")
            banner.frame(height: 96)

            HStack(spacing: 8) {
                ForEach(game.stalls.indices, id: \.self) { index in
                    StallView(stall: game.stalls[index], markColor: markColor(for: index))
                        .contentShape(Rectangle())
                        .onTapGesture { game.pick(index) }
                }
            }
            .frame(minHeight: 180, maxHeight: 300)
            .padding(.top, 20)

            Spacer(minLength: 0)
            footer.frame(minHeight: 110)
        }
        .padding()
        .onAppear { game.startIfNeeded() }
    }

    /// 고른 칸에만 결과를 테두리로 보여 준다. 끝난 뒤 같이 열린 다른 칸에는 없다.
    private func markColor(for index: Int) -> Color? {
        guard game.picked == index, let stall = game.openedStall else { return nil }
        return stall.isTerror ? .red : .green
    }

    @ViewBuilder private var banner: some View {
        if let stall = game.openedStall {
            Text(stall.isTerror ? "WARNING!!!!!!!!" : "SAFE")
                .font(.system(size: stall.isTerror ? 44 : 64, weight: .black))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .foregroundStyle(stall.isTerror ? .yellow : .black)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(stall.isTerror ? .red : .green, in: RoundedRectangle(cornerRadius: 20))
        } else {
            GameBanner(kind: .guide(title: "\(game.round)번째 화장실",
                                    detail: "칸 \(game.stalls.count)개 중 테러 \(game.terrorCount)칸. 하나 골라 여세요"))
        }
    }

    @ViewBuilder private var footer: some View {
        if game.isOver {
            VStack(spacing: 12) {
                Text(game.score > 0 ? "SAFE \(game.score)칸 가고 테러 당했습니다." : "첫 칸부터 테러 당했습니다.")
                    .font(.title3.bold())
                Text(game.isNewBest ? "내 최고 기록입니다." : "최고 기록은 \(best)칸.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                GameButton(title: "다시 하기") { game.restart() }
            }
        } else {
            Text("🪰 파리 · 💨 냄새 · 🧻 휴지를 잘 보세요.\n깨끗한 칸에도 가끔 속임수가 있어요.")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
    }
}

/// 칸 하나. 안쪽 위에 문이 있고, 열리면 왼쪽 경첩으로 돌아간다.
private struct StallView: View {
    let stall: Stall
    let markColor: Color?
    /// 파리와 냄새가 위아래로 떠다니는 움직임
    @State private var isFloating = false

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color.stallInside)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.ink, lineWidth: 3))
                ToiletDrawing(isTerror: stall.isTerror, width: width)
                    .position(x: width / 2, y: height * 0.62)

                door(width: width, height: height)
                    .rotation3DEffect(.degrees(stall.isOpen ? -105 : 0),
                                      axis: (x: 0, y: 1, z: 0),
                                      anchor: .leading,
                                      perspective: 0.45)

                if !stall.isOpen {
                    ForEach(stall.hints, id: \.self) { hint in
                        Text(hint.emoji)
                            .font(.system(size: min(30, width * 0.36)))
                            .position(position(of: hint, width: width, height: height))
                            .offset(y: hint == .paper ? 0 : (isFloating ? -5 : 5))
                            .rotationEffect(.degrees(hint == .fly && isFloating ? 12 : 0))
                    }
                }

                if let markColor {
                    RoundedRectangle(cornerRadius: 8).stroke(markColor, lineWidth: 6).padding(-5)
                }
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) { isFloating = true }
        }
    }

    private func door(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.stallDoor)
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.ink, lineWidth: 3))
            // 비어 있음 표시
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(red: 0.24, green: 0.75, blue: 0.42))
                .overlay(RoundedRectangle(cornerRadius: 3).stroke(Color.ink, lineWidth: 2))
                .frame(width: width * 0.16, height: 9)
                .position(x: width * 0.78, y: height * 0.44)
            // 손잡이
            Capsule()
                .fill(Color(white: 0.8))
                .overlay(Capsule().stroke(Color.ink, lineWidth: 2))
                .frame(width: 6, height: 22)
                .position(x: width * 0.86, y: height * 0.53)
        }
    }

    private func position(of hint: StallHint, width: CGFloat, height: CGFloat) -> CGPoint {
        switch hint {
        case .fly: return CGPoint(x: width * 0.7, y: -16)
        case .stink: return CGPoint(x: width * 0.3, y: -14)
        case .paper: return CGPoint(x: width * 0.35, y: height - 8)
        }
    }
}

/// 앞에서 본 변기. 테러 칸은 확인 화면처럼 안쪽을 무지개로 가린다.
private struct ToiletDrawing: View {
    let isTerror: Bool
    let width: CGFloat

    var body: some View {
        VStack(spacing: -4) {
            // 물탱크
            porcelain(width: width * 0.5, height: width * 0.24)
            seat.zIndex(1)
            // 받침
            porcelain(width: width * 0.32, height: width * 0.26)
        }
    }

    private func porcelain(width: CGFloat, height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(.white)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.ink, lineWidth: 2.5))
            .frame(width: width, height: height)
    }

    private var seat: some View {
        ZStack {
            Ellipse()
                .fill(.white)
                .overlay(Ellipse().stroke(Color.ink, lineWidth: 2.5))
                .frame(width: width * 0.74, height: width * 0.4)
            if isTerror {
                RainbowMask().frame(width: width * 0.6, height: width * 0.3)
            } else {
                Ellipse()
                    .fill(Color(red: 0.70, green: 0.88, blue: 0.97))
                    .overlay(Ellipse().stroke(Color.ink, lineWidth: 2))
                    .frame(width: width * 0.48, height: width * 0.22)
                Text("✨")
                    .font(.system(size: width * 0.2))
                    .offset(x: width * 0.3, y: -width * 0.2)
            }
        }
    }
}
