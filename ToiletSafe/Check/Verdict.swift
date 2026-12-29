/// 화면에 보여 줄 판정
enum Verdict: Equatable {
    /// 변기를 아직 못 찾음
    case searching
    /// 뚜껑이 닫혀 있는 것 같음
    case lidClosed
    /// 안쪽 확인 중
    case checking
    case safe
    /// 애매함. 다시 비춰 달라고 안내한다.
    case caution(CautionReason)
    /// 뭔가 있음. 애매한 채로 오래 가도 여기로 온다.
    case warning

    var isCaution: Bool {
        if case .caution = self { return true }
        return false
    }
}

enum CautionReason: Equatable {
    case dark, tooClose, shaky, unclear

    var hint: String {
        switch self {
        case .dark: return "너무 어두워요 · 플래시를 켰어요"
        case .tooClose: return "너무 가까워요 · 한 걸음 뒤로"
        case .shaky: return "흔들려요 · 잠깐 멈춰 주세요"
        case .unclear: return "잘 안 보여요 · 정면에서 비춰 주세요"
        }
    }
}
