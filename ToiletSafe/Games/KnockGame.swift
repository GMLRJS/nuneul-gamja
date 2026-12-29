import AudioToolbox
import SwiftUI

/// 노크 대답: 밖에서 두드린 박자를 문을 두드려 그대로 따라 한다.
/// 박자가 틀리거나 늦으면 문이 열려서 끝난다. 갈수록 노크가 늘고 빨라진다.
@MainActor
final class KnockGame: ObservableObject {
    enum Phase {
        case ready, listen, answer, good, over
    }

    /// 다음 노크까지 쉬는 길이. 값은 박자 수다.
    enum Gap: Int, CaseIterable {
        case short = 1, long

        var opposite: Gap { self == .short ? .long : .short }
    }

    @Published private(set) var phase: Phase = .ready
    @Published private(set) var score = 0
    @Published private(set) var gaps: [Gap] = []
    /// 밖에서 두드린 횟수
    @Published private(set) var heardCount = 0
    /// 대답으로 두드린 횟수
    @Published private(set) var answeredCount = 0
    /// 늦어서 끝났는지. 아니면 너무 빨리 두드린 것이다.
    @Published private(set) var wasLate = false
    @Published private(set) var isNewBest = false

    private var task: Task<Void, Never>?
    private var lastTap: ContinuousClock.Instant?
    private let clock = ContinuousClock()
    private let outsideImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let insideImpact = UIImpactFeedbackGenerator(style: .medium)
    /// 시스템 소리로 틀어서 무음 모드에서는 안 나고, 켜 둔 물소리도 끊기지 않는다.
    private let knockSound: SystemSoundID = {
        var id: SystemSoundID = 0
        if let url = Bundle.main.url(forResource: "knock", withExtension: "wav") {
            AudioServicesCreateSystemSoundID(url as CFURL, &id)
        }
        return id
    }()

    deinit { AudioServicesDisposeSystemSoundID(knockSound) }

    var knockCount: Int { gaps.count + 1 }

    /// 한 박자의 길이(초)
    private var beat: Double { max(0.25, 0.42 - 0.012 * Double(score)) }
    /// 이만큼까지는 빠르거나 늦어도 맞은 것으로 친다.
    private var tolerance: Double { beat * 0.45 }

    private func seconds(of gap: Gap) -> Double { Double(gap.rawValue) * beat }

    // MARK: - 시작과 정지

    func start() {
        score = 0
        isNewBest = false
        playRound()
    }

    /// 화면을 떠나면 하던 판을 멈춘다. 그러지 않으면 다른 탭에서 노크가 울린다.
    func stop() {
        task?.cancel()
        if phase != .over { phase = .ready }
    }

    // MARK: - 한 판

    private func playRound() {
        gaps = makeGaps()
        heardCount = 0
        answeredCount = 0
        lastTap = nil
        phase = .listen
        task?.cancel()
        task = Task {
            guard await knockOutside() else { return }
            phase = .answer
            autoPlay()
            await failIfNoTap(within: 2.5)
        }
    }

    private func makeGaps() -> [Gap] {
        let count = min(8, 3 + score / 3)
        var gaps = (1..<count).map { _ in Bool.random() ? Gap.short : .long }
        // 처음 몇 판이 지나면 간격이 전부 같은 쉬운 박자는 내지 않는다.
        if score >= 2, Set(gaps).count == 1, let index = gaps.indices.randomElement() {
            gaps[index] = gaps[index].opposite
        }
        return gaps
    }

    /// - Returns: 끝까지 두드렸는지. 중간에 멈추면 false
    private func knockOutside() async -> Bool {
        var next = clock.now + .seconds(0.8)
        for index in 0..<knockCount {
            if index > 0 { next += .seconds(seconds(of: gaps[index - 1])) }
            guard await wait(until: next) else { return false }
            heardCount = index + 1
            outsideImpact.impactOccurred()
            AudioServicesPlaySystemSound(knockSound)
        }
        return await wait(until: next + .seconds(0.25))
    }

    func tap() {
        guard phase == .answer else { return }
        let now = clock.now
        insideImpact.impactOccurred()
        AudioServicesPlaySystemSound(knockSound)

        answeredCount += 1
        if let lastTap {
            let expected = seconds(of: gaps[answeredCount - 2])
            let actual = lastTap.duration(to: now) / .seconds(1)
            if abs(actual - expected) > tolerance {
                fail(late: actual > expected)
                return
            }
        }
        lastTap = now

        task?.cancel()
        if answeredCount == knockCount {
            succeed()
        } else {
            let limit = seconds(of: gaps[answeredCount - 1]) + tolerance + 0.03
            task = Task { await failIfNoTap(within: limit) }
        }
    }

    private func succeed() {
        phase = .good
        score += 1
        if MiniGame.knock.saveIfBest(score) { isNewBest = true }
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        task = Task {
            guard await wait(until: clock.now + .seconds(0.9)) else { return }
            playRound()
        }
    }

    private func fail(late: Bool) {
        task?.cancel()
        wasLate = late
        phase = .over
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    private func failIfNoTap(within seconds: Double) async {
        guard await wait(until: clock.now + .seconds(seconds)), phase == .answer else { return }
        fail(late: true)
    }

    /// - Returns: 기다리는 동안 취소되면 false
    private func wait(until instant: ContinuousClock.Instant) async -> Bool {
        try? await Task.sleep(until: instant, tolerance: .zero, clock: clock)
        return !Task.isCancelled
    }

    // MARK: - 시험용

    /// `-autoPlay N`: N번 맞게 대답하고 그다음은 길고 짧은 것을 바꿔 틀린다.
    private func autoPlay() {
        let correctRounds = LaunchOptions.autoPlay
        guard correctRounds > 0 else { return }
        let answer = score < correctRounds ? gaps : gaps.map(\.opposite)
        let waits = answer.map { seconds(of: $0) }
        Task {
            var next = clock.now + .seconds(0.4)
            for index in 0...waits.count {
                if index > 0 { next += .seconds(waits[index - 1]) }
                guard await wait(until: next), phase == .answer else { break }
                tap()
            }
            print("KNOCK score=\(score) phase=\(phase) late=\(wasLate)")
        }
    }
}
