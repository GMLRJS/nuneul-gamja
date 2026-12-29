import CoreML
import Vision

/// 카메라 프레임에서 변기를 찾는다.
final class ToiletFinder {
    let kind: ToiletBox.Kind
    private let request: VNCoreMLRequest?

    /// 직접 학습한 ToiletBowl이 앱에 들어 있으면 그것을, 없으면 YOLOv3 Tiny를 쓴다.
    init() {
        let bowlModel = Bundle.main.url(forResource: "ToiletBowl", withExtension: "mlmodelc")
            .flatMap { try? MLModel(contentsOf: $0) }
        kind = bowlModel == nil ? .wholeToilet : .bowl

        if let model = bowlModel ?? (try? YOLOv3Tiny(configuration: MLModelConfiguration()).model),
           let visionModel = try? VNCoreMLModel(for: model) {
            let request = VNCoreMLRequest(model: visionModel)
            request.imageCropAndScaleOption = .scaleFill
            self.request = request
        } else {
            request = nil
        }
    }

    /// 여러 개가 보이면 가장 큰 것, 곧 가장 가까운 변기를 고른다.
    func find(in pixels: CVPixelBuffer) -> CGRect? {
        guard let request else { return nil }
        try? VNImageRequestHandler(cvPixelBuffer: pixels, orientation: .up).perform([request])

        let objects = request.results as? [VNRecognizedObjectObservation] ?? []
        let toilets = objects.filter(isToilet)
        guard let box = toilets.map(\.boundingBox).max(by: { $0.area < $1.area }) else { return nil }

        // Vision은 왼쪽 아래가 원점이라 위아래를 뒤집는다.
        return CGRect(x: box.minX, y: 1 - box.maxY, width: box.width, height: box.height)
    }

    private func isToilet(_ object: VNRecognizedObjectObservation) -> Bool {
        let name = kind == .bowl ? "bowl" : "toilet"
        guard let label = object.labels.first(where: { $0.identifier == name }) else { return false }
        return label.confidence >= Tuning.toiletMinConfidence
    }
}

private extension CGRect {
    var area: CGFloat { width * height }
}
