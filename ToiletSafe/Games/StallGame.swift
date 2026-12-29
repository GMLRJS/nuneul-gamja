import SwiftUI

/// 테러 칸을 알아볼 단서. 깨끗한 칸에도 가끔 가짜로 붙는다.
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

struct Stall {
    let isTerror: Bool
    let hints: [StallHint]
    var isOpen = false
}

/// 칸 고르기: 문 하나를 골라 연다. 깨끗하면 다음 화장실로 가고, 테러 칸이면 끝난다.
@MainActor
final class StallGame: ObservableObject {
    private static let doorSeconds = 0.45

    @Published private(set) var round = 1
    @Published private(set) var score = 0
    @Published private(set) var stalls: [Stall] = []
    @Published private(set) var picked: Int?
    @Published private(set) var isOver = false
    @Published private(set) var isNewBest = false

    /// 다시 하면 이전 판에서 예약해 둔 동작을 버리려고 센다.
    private var generation = 0

    var terrorCount: Int { stalls.filter(\.isTerror).count }

    /// 골라서 문이 열린 칸
    var openedStall: Stall? {
        guard let picked, stalls[picked].isOpen else { return nil }
        return stalls[picked]
    }

    func startIfNeeded() {
        guard stalls.isEmpty else { return }
        if LaunchOptions.stallRound > 0 {
            round = LaunchOptions.stallRound
            score = round - 1
        }
        enterRestroom()
        if LaunchOptions.opensTerrorStall, let terror = stalls.firstIndex(where: \.isTerror) {
            after(0.8) { self.pick(terror) }
        }
    }

    func restart() {
        generation += 1
        round = 1
        score = 0
        isOver = false
        isNewBest = false
        enterRestroom()
    }

    func pick(_ index: Int) {
        guard picked == nil, !isOver else { return }
        picked = index
        withAnimation(.easeInOut(duration: Self.doorSeconds)) { stalls[index].isOpen = true }
        after(Self.doorSeconds) {
            if self.stalls[index].isTerror {
                self.finish()
            } else {
                self.passRound()
            }
        }
    }

    private func passRound() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        score += 1
        MiniGame.stall.saveIfBest(score)
        after(0.9) {
            self.round += 1
            self.enterRestroom()
        }
    }

    private func finish() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        // 기록은 한 칸 갈 때마다 저장하므로, 최고 기록과 같으면 이번 판이 최고다.
        isNewBest = score > 0 && score >= MiniGame.stall.best
        MiniGame.stall.saveIfBest(score)
        isOver = true
        after(0.7) {
            withAnimation(.easeInOut(duration: Self.doorSeconds)) {
                for index in self.stalls.indices { self.stalls[index].isOpen = true }
            }
        }
    }

    /// 갈수록 칸과 테러 칸이 늘고, 진짜 단서는 줄고, 가짜 단서는 는다.
    private func enterRestroom() {
        let level = round - 1
        let stallCount = min(5, 3 + level / 3)
        let terrorCount = min(stallCount - 1, 1 + level / 4)
        let hintChance = max(0.35, 0.9 - 0.06 * Double(level))
        let fakeChance = min(0.45, 0.1 + 0.04 * Double(level))

        stalls = (0..<stallCount).map { index in
            let isTerror = index < terrorCount
            return Stall(isTerror: isTerror,
                         hints: isTerror ? realHints(chance: hintChance) : fakeHints(chance: fakeChance))
        }
        .shuffled()
        picked = nil
    }

    private func realHints(chance: Double) -> [StallHint] {
        guard happens(chance) else { return [] }
        return Array(StallHint.allCases.shuffled().prefix(happens(chance / 2) ? 2 : 1))
    }

    private func fakeHints(chance: Double) -> [StallHint] {
        guard happens(chance), let hint = StallHint.allCases.randomElement() else { return [] }
        return [hint]
    }

    private func happens(_ chance: Double) -> Bool {
        Double.random(in: 0..<1) < chance
    }

    /// 그사이 [다시 하기]를 누르면 실행하지 않는다.
    private func after(_ seconds: Double, _ action: @escaping @MainActor () -> Void) {
        let scheduled = generation
        Task {
            try? await Task.sleep(for: .seconds(seconds))
            guard scheduled == generation else { return }
            action()
        }
    }
}
