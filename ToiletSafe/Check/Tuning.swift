import Foundation

/// 판정 기준값. 실제 화장실에서 써 보면서 조정하는 숫자들.
enum Tuning {
    // MARK: 변기 찾기

    static let toiletMinConfidence: Float = 0.25
    /// 변기를 놓쳐도 이 프레임 수만큼은 마지막 위치를 유지한다.
    static let keepBoxFrames = 15
    /// 프레임 사이에 상자 중심이 이보다 많이 움직이면 흔들림
    static let shakyMove: CGFloat = 0.05
    /// 상자 가로나 세로가 화면의 이 비율을 넘으면 너무 가까움
    static let tooCloseSize: CGFloat = 0.92

    // MARK: 한 프레임의 색

    /// 갈색·노란색 픽셀이 이 비율보다 많으면 뭔가 있음
    static let dirtyRatio: Double = 0.02
    /// 밝기 편차가 이보다 작으면 무늬 없는 판, 곧 닫힌 뚜껑으로 본다.
    static let lidFlatStd: Double = 0.045
    /// 이보다 어두우면 색을 믿을 수 없음
    static let minBrightness: Double = 0.18

    // MARK: 여러 프레임을 모은 판정

    /// 이만큼은 모여야 판정을 시작한다.
    static let minReadings = 4
    static let maxReadings = 12
    /// SAFE가 되려면 이만큼 연속으로 깨끗해야 한다.
    static let safeStreak = 8
    /// 최근 판정 중 "뭔가 있음"이 이만큼이면 WARNING
    static let dirtyToWarn = 3
    /// CAUTION이 이보다 오래 가면 WARNING
    static let cautionMaxSeconds: TimeInterval = 3
}
