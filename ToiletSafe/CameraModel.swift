import AVFoundation
import CoreImage
import CoreML
import UIKit
import Vision

/// 화면에 보여줄 판정 상태
enum Verdict: Equatable {
    case searching   // 변기를 아직 못 찾음
    case lidClosed   // 뚜껑이 닫혀 있는 것 같음
    case checking    // 안쪽 확인 중
    case safe        // 깨끗함
    case warning     // 뭔가 있음 (또는 판단 불가)
}

/// 판정 기준값. 실제 화장실에서 써 보면서 조정하는 숫자들.
enum Tuning {
    static let toiletMinConfidence: Float = 0.25
    /// 이 비율보다 갈색·노란색 픽셀이 많으면 "뭔가 있음"
    static let dirtyRatio: Double = 0.02
    /// 밝기 편차가 이보다 작으면 무늬 없는 판(닫힌 뚜껑)으로 봄
    static let lidFlatStd: Double = 0.045
    /// 너무 어두우면 판단 불가 → WARNING
    static let minBrightness: Double = 0.18
    /// SAFE가 되려면 연속으로 깨끗해야 하는 횟수
    static let safeStreak = 8
    /// 변기를 놓쳐도 이 프레임 수만큼은 마지막 위치를 유지
    static let keepBoxFrames = 15
}

final class CameraModel: NSObject, ObservableObject, AVCaptureVideoDataOutputSampleBufferDelegate {
    let session = AVCaptureSession()

    /// 변기 전체 위치 (세로 화면 기준 0~1, 왼쪽 위가 원점)
    @Published var toiletBox: CGRect?
    @Published var verdict: Verdict = .searching
    @Published var permissionDenied = false
    /// 카메라 영상의 가로/세로 비율 (세로 화면)
    let imageAspect: CGFloat = 720.0 / 1280.0

    private let queue = DispatchQueue(label: "camera.queue")
    private var configured = false
    private var request: VNCoreMLRequest?
    private let ciContext = CIContext(options: [.workingColorSpace: NSNull()])

    private var smoothBox: CGRect?
    private var missCount = 0
    private var history: [Reading] = []
    private var frameCount = 0

    private enum Reading { case clean, dirty, flat, dark }

    // MARK: - 변기 안쪽 영역 계산 (화면 가림과 분석이 같은 식을 씀)

    /// 무지개로 가릴 영역: 변기 상자에서 물탱크 쪽 위를 뺀 아래 부분 (넉넉하게)
    static func maskRect(for box: CGRect) -> CGRect {
        CGRect(x: box.minX + box.width * 0.04,
               y: box.minY + box.height * 0.22,
               width: box.width * 0.92,
               height: box.height * 0.80)
    }

    /// 실제 분석할 영역: 가림 영역의 가운데 (테두리·바닥 제외)
    static func analyzeRect(for box: CGRect) -> CGRect {
        let m = maskRect(for: box)
        return CGRect(x: m.minX + m.width * 0.22,
                      y: m.minY + m.height * 0.25,
                      width: m.width * 0.56,
                      height: m.height * 0.55)
    }

    // MARK: - 시작/정지

    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            run()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { ok in
                if ok { self.run() } else { DispatchQueue.main.async { self.permissionDenied = true } }
            }
        default:
            permissionDenied = true
        }
    }

    func stop() {
        queue.async { if self.session.isRunning { self.session.stopRunning() } }
    }

    private func run() {
        queue.async {
            self.configure()
            if !self.session.isRunning { self.session.startRunning() }
        }
    }

    private func configure() {
        guard !configured else { return }
        configured = true

        // 변기 인식 모델 (COCO 80종 중 "toilet")
        if let ml = try? YOLOv3Tiny(configuration: MLModelConfiguration()).model,
           let vnModel = try? VNCoreMLModel(for: ml) {
            let r = VNCoreMLRequest(model: vnModel)
            r.imageCropAndScaleOption = .scaleFill
            request = r
        }

        session.beginConfiguration()
        session.sessionPreset = .hd1280x720
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            session.commitConfiguration()
            return
        }
        session.addInput(input)

        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.setSampleBufferDelegate(self, queue: queue)
        if session.canAddOutput(output) { session.addOutput(output) }
        if let conn = output.connection(with: .video), conn.isVideoRotationAngleSupported(90) {
            conn.videoRotationAngle = 90   // 세로 영상으로 받기
        }
        session.commitConfiguration()
    }

    // MARK: - 프레임 처리

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        frameCount += 1
        guard frameCount % 2 == 0, let pixel = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let found = detectToilet(pixel)
        if let found {
            missCount = 0
            if let s = smoothBox {
                smoothBox = lerp(s, found, 0.5)
            } else {
                smoothBox = found
            }
        } else {
            missCount += 1
            if missCount > Tuning.keepBoxFrames {
                smoothBox = nil
                history.removeAll()
            }
        }

        if let box = smoothBox, found != nil {
            history.append(analyze(pixel, region: CameraModel.analyzeRect(for: box)))
            if history.count > 12 { history.removeFirst() }
        }

        let box = smoothBox
        let v = decide(hasBox: box != nil)
        DispatchQueue.main.async {
            self.toiletBox = box
            self.verdict = v
        }
    }

    private func detectToilet(_ pixel: CVPixelBuffer) -> CGRect? {
        guard let request else { return nil }
        let handler = VNImageRequestHandler(cvPixelBuffer: pixel, orientation: .up)
        try? handler.perform([request])
        let toilets = (request.results as? [VNRecognizedObjectObservation] ?? []).filter { obs in
            obs.labels.first(where: { $0.identifier == "toilet" }).map { $0.confidence >= Tuning.toiletMinConfidence } ?? false
        }
        guard let best = toilets.max(by: { $0.boundingBox.area < $1.boundingBox.area }) else { return nil }
        let b = best.boundingBox
        // Vision은 왼쪽 아래가 원점 → 왼쪽 위 원점으로 바꿈
        return CGRect(x: b.minX, y: 1 - b.maxY, width: b.width, height: b.height)
    }

    /// 분석 영역을 48x48로 줄여 색을 셈
    private func analyze(_ pixel: CVPixelBuffer, region: CGRect) -> Reading {
        let w = CGFloat(CVPixelBufferGetWidth(pixel))
        let h = CGFloat(CVPixelBufferGetHeight(pixel))
        let r = region.intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        guard r.width > 0.02, r.height > 0.02 else { return .dark }

        // Core Image는 왼쪽 아래가 원점
        let crop = CGRect(x: r.minX * w, y: (1 - r.maxY) * h, width: r.width * w, height: r.height * h)
        let size = 48
        let img = CIImage(cvPixelBuffer: pixel)
            .cropped(to: crop)
            .transformed(by: CGAffineTransform(translationX: -crop.minX, y: -crop.minY))
            .transformed(by: CGAffineTransform(scaleX: CGFloat(size) / crop.width, y: CGFloat(size) / crop.height))

        var buf = [UInt8](repeating: 0, count: size * size * 4)
        ciContext.render(img, toBitmap: &buf, rowBytes: size * 4,
                         bounds: CGRect(x: 0, y: 0, width: size, height: size),
                         format: .RGBA8, colorSpace: nil)

        var dirty = 0.0, sumV = 0.0, sumV2 = 0.0
        let n = Double(size * size)
        for i in stride(from: 0, to: buf.count, by: 4) {
            let (hue, sat, val) = hsv(Double(buf[i]) / 255, Double(buf[i + 1]) / 255, Double(buf[i + 2]) / 255)
            sumV += val; sumV2 += val * val
            if hue >= 8, hue <= 48, sat > 0.30, val > 0.10, val < 0.78 {
                dirty += 1          // 갈색 계열
            } else if hue > 40, hue <= 65, sat > 0.38, val > 0.35 {
                dirty += 0.5        // 진한 노란색 (소변)
            }
        }
        let mean = sumV / n
        let std = (max(0, sumV2 / n - mean * mean)).squareRoot()

        if mean < Tuning.minBrightness { return .dark }
        if dirty / n > Tuning.dirtyRatio { return .dirty }
        if std < Tuning.lidFlatStd { return .flat }
        return .clean
    }

    private func decide(hasBox: Bool) -> Verdict {
        guard hasBox else { return .searching }
        guard history.count >= 4 else { return .checking }
        let recent = history.suffix(Tuning.safeStreak)
        if recent.filter({ $0 == .flat }).count >= recent.count - 1 { return .lidClosed }
        if recent.count >= Tuning.safeStreak, recent.allSatisfy({ $0 == .clean }) { return .safe }
        if recent.count < Tuning.safeStreak && !recent.contains(where: { $0 == .dirty || $0 == .dark }) {
            return .checking
        }
        return .warning   // 뭔가 있거나 애매하면 경고
    }

    private func lerp(_ a: CGRect, _ b: CGRect, _ t: CGFloat) -> CGRect {
        CGRect(x: a.minX + (b.minX - a.minX) * t,
               y: a.minY + (b.minY - a.minY) * t,
               width: a.width + (b.width - a.width) * t,
               height: a.height + (b.height - a.height) * t)
    }

    private func hsv(_ r: Double, _ g: Double, _ b: Double) -> (Double, Double, Double) {
        let mx = max(r, g, b), mn = min(r, g, b), d = mx - mn
        var hue = 0.0
        if d > 0 {
            if mx == r { hue = 60 * ((g - b) / d).truncatingRemainder(dividingBy: 6) }
            else if mx == g { hue = 60 * ((b - r) / d + 2) }
            else { hue = 60 * ((r - g) / d + 4) }
        }
        if hue < 0 { hue += 360 }
        return (hue, mx == 0 ? 0 : d / mx, mx)
    }
}

private extension CGRect {
    var area: CGFloat { width * height }
}
