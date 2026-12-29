import CoreGraphics

/// 카메라 화면에서 찾은 변기의 위치. 세로 화면 기준 0~1이고 왼쪽 위가 원점이다.
///
/// 화면을 가리는 영역과 색을 보는 영역이 어긋나지 않도록 둘 다 여기서 계산한다.
struct ToiletBox: Equatable {
    /// 모델에 따라 상자가 뜻하는 범위가 다르다.
    enum Kind {
        /// 직접 학습한 ToiletBowl: 상자가 곧 변기 안쪽
        case bowl
        /// YOLOv3 Tiny: 물탱크까지 포함한 변기 전체
        case wholeToilet
    }

    let rect: CGRect
    let kind: Kind

    /// 무지개로 가릴 영역. 변기 전체 상자라면 물탱크가 있는 위쪽을 빼고 넉넉하게 잡는다.
    var maskRect: CGRect {
        switch kind {
        case .bowl:
            return rect
        case .wholeToilet:
            return CGRect(x: rect.minX + rect.width * 0.04,
                          y: rect.minY + rect.height * 0.22,
                          width: rect.width * 0.92,
                          height: rect.height * 0.80)
        }
    }

    /// 색을 볼 영역. 테두리와 바닥이 섞이지 않게 가린 영역의 가운데만 쓴다.
    var analyzeRect: CGRect {
        let mask = maskRect
        return CGRect(x: mask.minX + mask.width * 0.22,
                      y: mask.minY + mask.height * 0.25,
                      width: mask.width * 0.56,
                      height: mask.height * 0.55)
    }

    /// 흔들릴 때 안이 비치지 않도록 가림막을 키우는 비율.
    /// 안쪽 상자는 딱 맞게 잡히므로 더 넉넉하게 키운다.
    var maskMargin: CGFloat {
        kind == .bowl ? 0.14 : 0.06
    }
}
