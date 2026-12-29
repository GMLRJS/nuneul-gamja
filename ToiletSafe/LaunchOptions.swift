import Foundation

/// 스크린샷과 시험에 쓰는 실행 옵션. 배포판에서는 전부 꺼져 있다.
///
///     -shotTab 3 -shotGame 1 -shotRound 5
enum LaunchOptions {
    /// 시작할 탭. 0이 아니면 카메라 권한 창이 뜨지 않게 확인 탭을 비워 둔다.
    static var tab: Int { integer("shotTab") }
    /// 바로 들어갈 게임
    static var game: MiniGame? { MiniGame(rawValue: integer("shotGame")) }
    /// 읽을거리에서 펼칠 제품. 0부터 센다.
    static var page: Int? { isSet("shotPage") ? integer("shotPage") : nil }
    /// 칸 고르기를 시작할 화장실 번호
    static var stallRound: Int { integer("shotRound") }
    /// 칸 고르기에서 테러 칸을 골라 끝난 장면
    static var opensTerrorStall: Bool { integer("shotEnd") > 0 }
    /// 게임을 자동으로 한다. 숫자의 뜻은 각 게임의 `autoPlay`에 있다.
    static var autoPlay: Int { integer("autoPlay") }
    /// 명사수 자동 실행에서 손을 흔드는 속도
    static var autoSpeed: Double { isSet("autoSpeed") ? UserDefaults.standard.double(forKey: "autoSpeed") : 0 }

    private static func isSet(_ key: String) -> Bool {
        #if DEBUG
        return UserDefaults.standard.object(forKey: key) != nil
        #else
        return false
        #endif
    }

    private static func integer(_ key: String) -> Int {
        isSet(key) ? UserDefaults.standard.integer(forKey: key) : 0
    }
}
