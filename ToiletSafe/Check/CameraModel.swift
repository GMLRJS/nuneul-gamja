import AVFoundation

/// 뒤쪽 카메라를 켜고, 프레임마다 변기를 찾아 판정한다.
final class CameraModel: NSObject, ObservableObject {
    @Published private(set) var toiletBox: ToiletBox?
    @Published private(set) var verdict: Verdict = .searching
    @Published private(set) var permissionDenied = false

    let session = AVCaptureSession()
    /// 세로로 받은 카메라 영상의 가로/세로 비율
    let imageAspect: CGFloat = 720.0 / 1280.0

    // 아래는 모두 queue에서만 쓴다.
    private let queue = DispatchQueue(label: "camera.queue")
    private var isConfigured = false
    private var device: AVCaptureDevice?
    private lazy var finder = ToiletFinder()
    private let analyzer = BowlAnalyzer()
    private var tracker = ToiletTracker()
    private var judge = VerdictJudge()
    private var frameCount = 0

    // MARK: - 시작과 정지

    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            run()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { granted in
                if granted {
                    self.run()
                } else {
                    DispatchQueue.main.async { self.permissionDenied = true }
                }
            }
        default:
            permissionDenied = true
        }
    }

    func stop() {
        queue.async {
            self.setTorch(false)
            if self.session.isRunning { self.session.stopRunning() }
            // 지난 판정이 남으면 다른 탭에서도 경고 진동이 계속 울리고, 돌아왔을 때 옛 결과가 보인다.
            self.tracker = ToiletTracker()
            self.judge = VerdictJudge()
            DispatchQueue.main.async {
                self.toiletBox = nil
                self.verdict = .searching
            }
        }
    }

    private func run() {
        queue.async {
            self.configure()
            if !self.session.isRunning { self.session.startRunning() }
        }
    }

    // MARK: - 카메라 설정

    private func configure() {
        guard !isConfigured else { return }
        isConfigured = true
        // 모델은 읽는 데 시간이 걸려서 카메라를 켜기 전에 읽어 둔다.
        _ = finder

        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .hd1280x720

        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: camera),
              session.canAddInput(input) else { return }
        session.addInput(input)
        device = camera

        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.setSampleBufferDelegate(self, queue: queue)
        if session.canAddOutput(output) { session.addOutput(output) }
        output.connection(with: .video)?.rotateToPortrait()
    }

    private func setTorch(_ isOn: Bool) {
        guard let device, device.hasTorch, (device.torchMode == .on) != isOn,
              (try? device.lockForConfiguration()) != nil else { return }
        device.torchMode = isOn ? .on : .off
        device.unlockForConfiguration()
    }

    // MARK: - 프레임 처리

    private func inspect(_ pixels: CVPixelBuffer) {
        let found = finder.find(in: pixels)
        tracker.update(with: found)
        let box = tracker.rect.map { ToiletBox(rect: $0, kind: finder.kind) }

        if let box {
            // 놓친 동안에는 마지막 위치에 변기가 있다는 보장이 없어 색을 보지 않는다.
            if found != nil { judge.add(analyzer.read(pixels, region: box.analyzeRect)) }
        } else {
            judge.forgetReadings()
        }

        let (verdict, needsLight) = judge.judge(box: box?.rect, isShaky: tracker.isShaky, now: Date())
        if needsLight { setTorch(true) }
        DispatchQueue.main.async {
            self.toiletBox = box
            self.verdict = verdict
        }
    }
}

extension CameraModel: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        // 두 프레임에 한 번만 본다. Tuning의 프레임 수도 이 기준이다.
        frameCount += 1
        guard frameCount.isMultiple(of: 2), let pixels = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        inspect(pixels)
    }
}

extension AVCaptureConnection {
    func rotateToPortrait() {
        if isVideoRotationAngleSupported(90) { videoRotationAngle = 90 }
    }
}
