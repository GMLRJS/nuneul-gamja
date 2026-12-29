import CoreGraphics

/// 프레임마다 조금씩 다른 상자를 부드럽게 잇는다. 잠깐 놓쳐도 가림막이 튀지 않게 마지막 위치를 유지한다.
struct ToiletTracker {
    private(set) var rect: CGRect?
    private(set) var isShaky = false
    private var missedFrames = 0

    mutating func update(with found: CGRect?) {
        guard let found else {
            missedFrames += 1
            if missedFrames > Tuning.keepBoxFrames { rect = nil }
            return
        }

        missedFrames = 0
        guard let last = rect else {
            rect = found
            return
        }
        isShaky = hypot(found.midX - last.midX, found.midY - last.midY) > Tuning.shakyMove
        rect = last.interpolated(to: found, by: 0.5)
    }
}

private extension CGRect {
    func interpolated(to other: CGRect, by ratio: CGFloat) -> CGRect {
        CGRect(x: minX + (other.minX - minX) * ratio,
               y: minY + (other.minY - minY) * ratio,
               width: width + (other.width - width) * ratio,
               height: height + (other.height - height) * ratio)
    }
}
