import Foundation

/// 프레임마다 나온 상태를 모아 판정한다. 한 프레임만 보면 조명과 손떨림 때문에 결과가 계속 깜빡인다.
///
/// 틀리면 사용자가 그대로 보게 되므로, 확실히 깨끗할 때만 SAFE를 낸다.
struct VerdictJudge {
    private var readings: [BowlReading] = []
    private var cautionSince: Date?

    mutating func add(_ reading: BowlReading) {
        readings.append(reading)
        if readings.count > Tuning.maxReadings { readings.removeFirst() }
    }

    mutating func forgetReadings() {
        readings.removeAll()
    }

    /// - Returns: 판정과, 어두워서 플래시가 필요한지
    mutating func judge(box: CGRect?, isShaky: Bool, now: Date) -> (verdict: Verdict, needsLight: Bool) {
        let verdict = currentVerdict(box: box, isShaky: isShaky)
        guard case .caution(let reason) = verdict else {
            cautionSince = nil
            return (verdict, false)
        }

        let since = cautionSince ?? now
        cautionSince = since
        let isTooLong = now.timeIntervalSince(since) > Tuning.cautionMaxSeconds
        return (isTooLong ? .warning : verdict, reason == .dark)
    }

    private func currentVerdict(box: CGRect?, isShaky: Bool) -> Verdict {
        guard let box else { return .searching }
        guard readings.count >= Tuning.minReadings else { return .checking }

        let recent = readings.suffix(Tuning.safeStreak)
        let hasEnough = recent.count >= Tuning.safeStreak
        if recent.count(of: .dirty) >= Tuning.dirtyToWarn { return .warning }
        if recent.count(of: .flat) >= recent.count - 1 { return .lidClosed }
        if hasEnough, recent.count(of: .clean) == recent.count { return .safe }
        if !hasEnough, !recent.contains(.dirty), !recent.contains(.dark) { return .checking }

        // 여기까지 오면 애매한 것이라 이유를 골라 안내한다.
        if readings.last == .dark { return .caution(.dark) }
        if max(box.width, box.height) > Tuning.tooCloseSize { return .caution(.tooClose) }
        return .caution(isShaky ? .shaky : .unclear)
    }
}

private extension Collection where Element: Equatable {
    func count(of element: Element) -> Int {
        filter { $0 == element }.count
    }
}
