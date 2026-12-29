import SwiftUI

/// 정면에서 본 소변기. 위는 좁은 아치, 아래는 앞으로 나온 넓은 받침이다. 그림과 판정이 같은 모양을 쓴다.
///
/// 좌표는 소변기 가운데가 (0, 0), 화면 가로 절반이 1이고 y는 아래로 갈수록 크다.
enum Urinal {
    static let body = outline(top: -1.02,
                              shoulder: CGPoint(x: 0.50, y: -0.52),
                              waist: CGPoint(x: 0.54, y: 0.12),
                              lip: CGPoint(x: 0.76, y: 0.42),
                              bottom: 0.86)

    static let hole = outline(top: -0.86,
                              shoulder: CGPoint(x: 0.36, y: -0.46),
                              waist: CGPoint(x: 0.40, y: 0.12),
                              lip: CGPoint(x: 0.58, y: 0.38),
                              bottom: 0.68)

    /// 파리가 다니는 곳. 구멍보다 조금 안쪽이다.
    static let flyArea = outline(top: -0.72,
                                 shoulder: CGPoint(x: 0.25, y: -0.42),
                                 waist: CGPoint(x: 0.29, y: 0.10),
                                 lip: CGPoint(x: 0.40, y: 0.32),
                                 bottom: 0.50)

    /// 받침 아래 몸통
    static let chin: Path = {
        var path = Path()
        path.move(to: CGPoint(x: -0.74, y: 0.46))
        path.addCurve(to: CGPoint(x: -0.24, y: 1.10),
                      control1: CGPoint(x: -0.68, y: 0.86),
                      control2: CGPoint(x: -0.34, y: 0.90))
        path.addLine(to: CGPoint(x: 0.24, y: 1.10))
        path.addCurve(to: CGPoint(x: 0.74, y: 0.46),
                      control1: CGPoint(x: 0.34, y: 0.90),
                      control2: CGPoint(x: 0.68, y: 0.86))
        path.closeSubpath()
        return path
    }()

    /// 오른쪽 반의 점들을 받아 좌우 대칭인 윤곽을 그린다. 위에서 시작해 오른쪽으로 내려갔다가 왼쪽으로 올라온다.
    private static func outline(top: CGFloat,
                                shoulder: CGPoint,
                                waist: CGPoint,
                                lip: CGPoint,
                                bottom: CGFloat) -> Path {
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        let archHeight = shoulder.y - top
        let bowlDepth = bottom - lip.y

        var path = Path()
        path.move(to: point(0, top))
        path.addCurve(to: shoulder,
                      control1: point(shoulder.x * 0.6, top),
                      control2: point(shoulder.x, shoulder.y - archHeight * 0.5))
        path.addLine(to: waist)
        path.addCurve(to: lip,
                      control1: point(waist.x + 0.01, waist.y + 0.14),
                      control2: point(lip.x, lip.y - 0.14))
        path.addCurve(to: point(0, bottom),
                      control1: point(lip.x, lip.y + bowlDepth * 0.6),
                      control2: point(lip.x * 0.6, bottom))

        path.addCurve(to: point(-lip.x, lip.y),
                      control1: point(-lip.x * 0.6, bottom),
                      control2: point(-lip.x, lip.y + bowlDepth * 0.6))
        path.addCurve(to: point(-waist.x, waist.y),
                      control1: point(-lip.x, lip.y - 0.14),
                      control2: point(-waist.x - 0.01, waist.y + 0.14))
        path.addLine(to: point(-shoulder.x, shoulder.y))
        path.addCurve(to: point(0, top),
                      control1: point(-shoulder.x, shoulder.y - archHeight * 0.5),
                      control2: point(-shoulder.x * 0.6, top))
        path.closeSubpath()
        return path
    }
}
