import CoreImage

/// 한 프레임에서 본 변기 안쪽의 상태
enum BowlReading {
    case clean, dirty, flat, dark
}

/// 변기 안쪽의 색을 세어 상태를 정한다.
final class BowlAnalyzer {
    /// 안쪽 영역을 이 크기로 줄여서 센다.
    private static let gridSize = 48

    /// 카메라 색을 그대로 세야 해서 색 공간 변환을 끈다.
    private let context = CIContext(options: [.workingColorSpace: NSNull()])

    func read(_ pixels: CVPixelBuffer, region: CGRect) -> BowlReading {
        let visible = region.intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        guard visible.width > 0.02, visible.height > 0.02 else { return .dark }

        let bytes = shrink(pixels, to: visible)
        var dirtyPixels = 0.0
        var brightnessSum = 0.0
        var brightnessSquareSum = 0.0
        for i in stride(from: 0, to: bytes.count, by: 4) {
            let color = HSV(red: Double(bytes[i]) / 255,
                            green: Double(bytes[i + 1]) / 255,
                            blue: Double(bytes[i + 2]) / 255)
            brightnessSum += color.value
            brightnessSquareSum += color.value * color.value
            dirtyPixels += color.dirtiness
        }

        let count = Double(Self.gridSize * Self.gridSize)
        let mean = brightnessSum / count
        let deviation = max(0, brightnessSquareSum / count - mean * mean).squareRoot()

        if mean < Tuning.minBrightness { return .dark }
        if dirtyPixels / count > Tuning.dirtyRatio { return .dirty }
        if deviation < Tuning.lidFlatStd { return .flat }
        return .clean
    }

    /// 영역만 잘라 `gridSize` 크기의 RGBA로 줄인다.
    private func shrink(_ pixels: CVPixelBuffer, to region: CGRect) -> [UInt8] {
        let width = CGFloat(CVPixelBufferGetWidth(pixels))
        let height = CGFloat(CVPixelBufferGetHeight(pixels))
        // Core Image는 왼쪽 아래가 원점이라 위아래를 뒤집는다.
        let crop = CGRect(x: region.minX * width,
                          y: (1 - region.maxY) * height,
                          width: region.width * width,
                          height: region.height * height)
        let size = Self.gridSize
        let image = CIImage(cvPixelBuffer: pixels)
            .cropped(to: crop)
            .transformed(by: CGAffineTransform(translationX: -crop.minX, y: -crop.minY))
            .transformed(by: CGAffineTransform(scaleX: CGFloat(size) / crop.width,
                                               y: CGFloat(size) / crop.height))

        var bytes = [UInt8](repeating: 0, count: size * size * 4)
        context.render(image,
                       toBitmap: &bytes,
                       rowBytes: size * 4,
                       bounds: CGRect(x: 0, y: 0, width: size, height: size),
                       format: .RGBA8,
                       colorSpace: nil)
        return bytes
    }
}

private struct HSV {
    /// 0~360
    let hue: Double
    let saturation: Double
    let value: Double

    init(red: Double, green: Double, blue: Double) {
        let high = max(red, green, blue)
        let range = high - min(red, green, blue)

        var hue = 0.0
        if range > 0 {
            if high == red {
                hue = 60 * ((green - blue) / range).truncatingRemainder(dividingBy: 6)
            } else if high == green {
                hue = 60 * ((blue - red) / range + 2)
            } else {
                hue = 60 * ((red - green) / range + 4)
            }
        }
        self.hue = hue < 0 ? hue + 360 : hue
        saturation = high == 0 ? 0 : range / high
        value = high
    }

    /// 더러운 픽셀로 치는 정도. 갈색은 1, 진한 노란색(소변)은 0.5
    var dirtiness: Double {
        let isBrown = (8...48).contains(hue) && saturation > 0.30 && value > 0.10 && value < 0.78
        if isBrown { return 1 }
        let isDeepYellow = hue > 40 && hue <= 65 && saturation > 0.38 && value > 0.35
        return isDeepYellow ? 0.5 : 0
    }
}
