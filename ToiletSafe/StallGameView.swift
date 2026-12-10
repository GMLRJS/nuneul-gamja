import SwiftUI

// 칸 고르기: 칸 문 중 하나를 골라 연다. 깨끗하면 SAFE + 다음 화장실, 테러 칸이면 끝.
// 테러 칸엔 단서(파리·냄새·휴지)가 붙기 쉽지만, 깨끗한 칸에도 가끔 가짜 단서가 붙는다.
// 최고 기록은 폰에만 저장 (앱이 인터넷을 안 쓰므로 순위표 없음).

enum StallHint: CaseIterable {
    case fly, stink, paper
    var emoji: String {
        switch self {
        case .fly: return "🪰"
        case .stink: return "💨"
        case .paper: return "🧻"
        }
    }
}

struct Stall: Identifiable {
    let id = UUID()
    let terror: Bool
    let hints: [StallHint]
    var open = false
}

let ink = Color(red: 0.11, green: 0.10, blue: 0.14)

struct StallGameView: View {
    @AppStorage("gameBest") private var best = 0
    @State private var round = 1
    @State private var score = 0
    @State private var stalls: [Stall] = []
    @State private var picked: Int?
    @State private var over = false
    @State private var newBest = false
    @State private var gen = 0   // 다시 하기 때 이전 판의 늦은 동작을 무시하려고

    var body: some View {
        VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("칸 고르기").font(.largeTitle.bold())
                Text("SAFE \(score)칸 · 최고 \(best)칸").font(.headline).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            banner.frame(height: 96)

            HStack(spacing: 8) {
                ForEach(stalls.indices, id: \.self) { i in
                    StallView(stall: stalls[i], mark: mark(i))
                        .contentShape(Rectangle())
                        .onTapGesture { pick(i) }
                }
            }
            .frame(minHeight: 180, maxHeight: 300)
            .padding(.top, 20)

            Spacer(minLength: 0)
            footer.frame(minHeight: 110)
        }
        .padding()
        .onAppear {
            guard stalls.isEmpty else { return }
            #if DEBUG
            // 스크린샷용: -shotRound N 이면 N번째 화장실, -shotEnd 1 이면 테러 칸을 골라 끝난 장면
            let d = UserDefaults.standard
            if d.integer(forKey: "shotRound") > 0 { round = d.integer(forKey: "shotRound"); score = round - 1 }
            newRound()
            if d.bool(forKey: "shotEnd"), let i = stalls.firstIndex(where: \.terror) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { pick(i) }
            }
            #else
            newRound()
            #endif
        }
    }

    private var terrors: Int { stalls.filter(\.terror).count }

    @ViewBuilder private var banner: some View {
        if let p = picked, stalls.indices.contains(p), stalls[p].open {
            if stalls[p].terror {
                Text("WARNING!!!!!!!!")
                    .font(.system(size: 44, weight: .black))
                    .minimumScaleFactor(0.5).lineLimit(1)
                    .foregroundStyle(.yellow)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.red, in: RoundedRectangle(cornerRadius: 20))
            } else {
                Text("SAFE")
                    .font(.system(size: 64, weight: .black))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.green, in: RoundedRectangle(cornerRadius: 20))
            }
        } else {
            VStack(spacing: 4) {
                Text("\(round)번째 화장실").font(.title2.bold())
                Text("칸 \(stalls.count)개 중 테러 \(terrors)칸. 하나 골라 여세요")
                    .font(.callout).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 20))
        }
    }

    @ViewBuilder private var footer: some View {
        if over {
            VStack(spacing: 12) {
                Text(score > 0 ? "SAFE \(score)칸 가고 테러 당했습니다." : "첫 칸부터 테러 당했습니다.")
                    .font(.title3.bold())
                Text(newBest ? "내 최고 기록입니다." : "최고 기록은 \(best)칸.")
                    .font(.callout).foregroundStyle(.secondary)
                Button { restart() } label: {
                    Text("다시 하기")
                        .font(.title3.bold())
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(.green, in: RoundedRectangle(cornerRadius: 16))
                        .foregroundStyle(.black)
                }
            }
        } else {
            Text("🪰 파리 · 💨 냄새 · 🧻 휴지를 잘 보세요.\n깨끗한 칸에도 가끔 속임수가 있어요.")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
    }

    /// 고른 칸은 초록/빨강 테두리, 끝난 뒤 열린 다른 칸은 표시 없음
    private func mark(_ i: Int) -> Color? {
        guard picked == i, stalls[i].open else { return nil }
        return stalls[i].terror ? .red : .green
    }

    private func newRound() {
        let n = min(5, 3 + (round - 1) / 3)
        let t = min(n - 1, 1 + (round - 1) / 4)
        let p = max(0.35, 0.9 - 0.06 * Double(round - 1))   // 테러 칸에 단서가 붙을 확률
        let q = min(0.45, 0.1 + 0.04 * Double(round - 1))   // 깨끗한 칸에 가짜 단서가 붙을 확률
        var kinds = Array(repeating: true, count: t) + Array(repeating: false, count: n - t)
        kinds.shuffle()
        stalls = kinds.map { bad in
            var h: [StallHint] = []
            if bad {
                if Double.random(in: 0..<1) < p {
                    h = Array(StallHint.allCases.shuffled().prefix(Double.random(in: 0..<1) < p / 2 ? 2 : 1))
                }
            } else if Double.random(in: 0..<1) < q {
                h = [StallHint.allCases.randomElement()!]
            }
            return Stall(terror: bad, hints: h)
        }
        picked = nil
    }

    private func pick(_ i: Int) {
        guard picked == nil, !over, stalls.indices.contains(i) else { return }
        picked = i
        let g = gen
        withAnimation(.easeInOut(duration: 0.45)) { stalls[i].open = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
            guard g == gen else { return }
            if stalls[i].terror {
                UINotificationFeedbackGenerator().notificationOccurred(.error)
                newBest = score > 0 && score >= best
                best = max(best, score)
                over = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                    guard g == gen else { return }
                    withAnimation(.easeInOut(duration: 0.45)) {
                        for k in stalls.indices { stalls[k].open = true }
                    }
                }
            } else {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
                score += 1
                best = max(best, score)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
                    guard g == gen else { return }
                    round += 1
                    newRound()
                }
            }
        }
    }

    private func restart() {
        gen += 1
        round = 1
        score = 0
        over = false
        newBest = false
        newRound()
    }
}

/// 칸 하나: 안쪽(변기) 위에 문이 있고, 열리면 문이 왼쪽 경첩으로 돌아감
struct StallView: View {
    let stall: Stall
    let mark: Color?
    @State private var bob = false

    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                // 안쪽
                RoundedRectangle(cornerRadius: 6)
                    .fill(Color(red: 0.86, green: 0.91, blue: 0.95))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(ink, lineWidth: 3))
                ToiletDrawing(terror: stall.terror, w: w)
                    .position(x: w / 2, y: h * 0.62)

                // 문
                ZStack {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color(red: 0.50, green: 0.65, blue: 0.79))
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(ink, lineWidth: 3))
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color(red: 0.24, green: 0.75, blue: 0.42))
                        .overlay(RoundedRectangle(cornerRadius: 3).stroke(ink, lineWidth: 2))
                        .frame(width: w * 0.16, height: 9)
                        .position(x: w * 0.78, y: h * 0.44)
                    Capsule()
                        .fill(Color(white: 0.8))
                        .overlay(Capsule().stroke(ink, lineWidth: 2))
                        .frame(width: 6, height: 22)
                        .position(x: w * 0.86, y: h * 0.53)
                }
                .rotation3DEffect(.degrees(stall.open ? -105 : 0), axis: (x: 0, y: 1, z: 0),
                                  anchor: .leading, perspective: 0.45)

                // 단서 (문이 닫혀 있을 때만)
                if !stall.open {
                    ForEach(Array(stall.hints.enumerated()), id: \.offset) { k, hint in
                        Text(hint.emoji)
                            .font(.system(size: min(30, w * 0.36)))
                            .position(hintSpot(hint, w: w, h: h))
                            .offset(y: hint == .paper ? 0 : (bob ? -5 : 5))
                            .rotationEffect(.degrees(hint == .fly && bob ? 12 : 0))
                    }
                }

                if let m = mark {
                    RoundedRectangle(cornerRadius: 8).stroke(m, lineWidth: 6).padding(-5)
                }
            }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) { bob = true }
        }
    }

    private func hintSpot(_ hint: StallHint, w: CGFloat, h: CGFloat) -> CGPoint {
        switch hint {
        case .fly: return CGPoint(x: w * 0.7, y: -16)
        case .stink: return CGPoint(x: w * 0.3, y: -14)
        case .paper: return CGPoint(x: w * 0.35, y: h - 8)
        }
    }
}

/// 앞에서 본 변기: 물탱크 + 시트 + 받침. 테러 칸은 안쪽을 무지개로 가림 (앱 확인 화면과 같은 방식)
struct ToiletDrawing: View {
    let terror: Bool
    let w: CGFloat

    var body: some View {
        VStack(spacing: -4) {
            RoundedRectangle(cornerRadius: 4)
                .fill(.white)
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(ink, lineWidth: 2.5))
                .frame(width: w * 0.5, height: w * 0.24)
            ZStack {
                Ellipse().fill(.white).overlay(Ellipse().stroke(ink, lineWidth: 2.5))
                    .frame(width: w * 0.74, height: w * 0.4)
                if terror {
                    RainbowMask().frame(width: w * 0.6, height: w * 0.3)
                } else {
                    Ellipse().fill(Color(red: 0.70, green: 0.88, blue: 0.97))
                        .overlay(Ellipse().stroke(ink, lineWidth: 2))
                        .frame(width: w * 0.48, height: w * 0.22)
                    Text("✨").font(.system(size: w * 0.2)).offset(x: w * 0.3, y: -w * 0.2)
                }
            }
            .zIndex(1)
            RoundedRectangle(cornerRadius: 4)
                .fill(.white)
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(ink, lineWidth: 2.5))
                .frame(width: w * 0.32, height: w * 0.26)
        }
    }
}
