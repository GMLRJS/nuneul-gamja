import SwiftUI

/// 게임 탭에 있는 게임들
enum MiniGame: Int, CaseIterable, Identifiable {
    case stall = 1, knock, shooter

    var id: Int { rawValue }

    var emoji: String {
        switch self {
        case .stall: return "🚪"
        case .knock: return "✊"
        case .shooter: return "🎯"
        }
    }

    var title: String {
        switch self {
        case .stall: return "칸 고르기"
        case .knock: return "노크 대답"
        case .shooter: return "명사수"
        }
    }

    var detail: String {
        switch self {
        case .stall: return "테러 칸을 피해 문을 열어요"
        case .knock: return "들은 박자 그대로 두드려요"
        case .shooter: return "소변기 안 파리를 다 맞혀요"
        }
    }

    var color: Color {
        switch self {
        case .stall: return .blue.opacity(0.35)
        case .knock: return .orange.opacity(0.4)
        case .shooter: return .yellow.opacity(0.32)
        }
    }

    // MARK: - 최고 기록 (폰에만 저장)

    /// UserDefaults 열쇠. 바꾸면 쓰던 사람의 기록이 사라진다.
    var bestKey: String {
        switch self {
        case .stall: return "gameBest"
        case .knock: return "knockBest"
        case .shooter: return "shooterBest"
        }
    }

    var recordUnit: String {
        switch self {
        case .stall: return "칸"
        case .knock: return "번"
        case .shooter: return "단계"
        }
    }

    var best: Int { UserDefaults.standard.integer(forKey: bestKey) }

    /// - Returns: 최고 기록을 넘어서 새로 저장했는지
    @discardableResult
    func saveIfBest(_ score: Int) -> Bool {
        guard score > best else { return false }
        UserDefaults.standard.set(score, forKey: bestKey)
        return true
    }
}
