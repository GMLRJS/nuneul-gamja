/// 명사수의 단계별 난이도
struct ShooterStage {
    let number: Int

    private var level: Double { Double(number - 1) }

    var flyCount: Int { min(6, number) }
    /// 제한 시간(초)
    var seconds: Double { max(9, 5 + 1.7 * Double(flyCount) - 0.1 * level) }
    var flyRadius: Double { max(0.095, 0.16 - 0.009 * level) }
    var flySpeed: Double { min(0.6, 0.07 * level) }
    /// 줄기가 저절로 흔들리는 폭
    var sway: Double { min(0.2, 0.03 + 0.018 * level) }
    /// 손 속도가 이보다 빠르면 나한테 튄다.
    var rushLimit: Double { max(2.2, 3.0 - 0.08 * level) }

    /// 줄기 세기. 3단계부터는 마지막 4초 동안 1에서 0.4까지 약해진다.
    func power(secondsLeft: Double) -> Double {
        number >= 3 ? min(1, 0.4 + 0.6 * secondsLeft / 4) : 1
    }
}
