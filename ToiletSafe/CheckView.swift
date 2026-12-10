import AVFoundation
import SwiftUI

struct CheckView: View {
    @StateObject private var camera = CameraModel()
    @State private var reveal = false
    @State private var flash = false
    /// 확인 탭이 보이는 동안에만 진동
    @State private var visible = false
    private let alarm = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                CameraPreview(session: camera.session)
                    .ignoresSafeArea()

                // 무지개 가림막: SAFE + "안쪽 보기"일 때만 걷힘
                if !(reveal && camera.verdict == .safe) {
                    let rect = maskFrame(in: geo.size)
                    RainbowMask()
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                        .animation(.easeOut(duration: 0.12), value: rect)
                }

                if camera.verdict == .warning {
                    Rectangle()
                        .strokeBorder(Color.red, lineWidth: 18)
                        .opacity(flash ? 1 : 0.25)
                        .ignoresSafeArea()
                }

                VStack {
                    StatusBanner(verdict: camera.verdict, flash: flash)
                    Spacer()
                    bottomPanel
                }
                .padding()

                if camera.permissionDenied {
                    Text("설정 > 눈을감자에서\n카메라를 허용해 주세요")
                        .multilineTextAlignment(.center)
                        .padding()
                        .background(.black.opacity(0.8), in: RoundedRectangle(cornerRadius: 16))
                }
            }
        }
        .background(Color.black)
        .onAppear { visible = true; camera.start() }
        .onDisappear { visible = false; camera.stop(); reveal = false; flash = false }
        .onChange(of: camera.verdict) { old, new in
            if new != .safe { reveal = false }
            guard visible else { return }
            if new == .safe && old != .safe {
                UINotificationFeedbackGenerator().notificationOccurred(.success)
            }
            if case .caution = new, !isCaution(old) {
                UINotificationFeedbackGenerator().notificationOccurred(.warning)
            }
        }
        .onReceive(alarm) { _ in
            guard visible, camera.verdict == .warning else { flash = false; return }
            flash.toggle()
            if flash { UINotificationFeedbackGenerator().notificationOccurred(.error) }
        }
    }

    private func isCaution(_ v: Verdict) -> Bool {
        if case .caution = v { return true }
        return false
    }

    @ViewBuilder private var bottomPanel: some View {
        switch camera.verdict {
        case .safe:
            Button {
                reveal.toggle()
            } label: {
                Label(reveal ? "다시 가리기" : "안쪽 보기", systemImage: reveal ? "eye.slash" : "eye")
                    .font(.title3.bold())
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.green, in: RoundedRectangle(cornerRadius: 16))
                    .foregroundStyle(.black)
            }
        case .warning:
            VStack(alignment: .leading, spacing: 8) {
                Label("뚜껑 닫기: 무지개 위쪽 끝을 잡고 앞으로 내리세요", systemImage: "arrow.down.circle.fill")
                Label("물 내리기: 물탱크 위나 옆, 벽의 버튼을 누르세요", systemImage: "drop.circle.fill")
                Label("내리고 나서 다시 비춰 보세요", systemImage: "arrow.clockwise.circle.fill")
            }
            .font(.callout.bold())
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(.black.opacity(0.75), in: RoundedRectangle(cornerRadius: 16))
        default:
            EmptyView()
        }
    }

    /// 변기를 찾았으면 그 안쪽, 못 찾았으면 화면 가운데를 크게 가림
    private func maskFrame(in size: CGSize) -> CGRect {
        guard let box = camera.toiletBox else {
            return CGRect(x: size.width * 0.12, y: size.height * 0.28,
                          width: size.width * 0.76, height: size.height * 0.44)
        }
        let r = CameraModel.maskRect(for: box)
        // 미리보기는 화면을 꽉 채우도록 잘려 보이므로 같은 방식으로 변환
        let a = camera.imageAspect
        let s = max(size.width / a, size.height)
        let shown = CGSize(width: a * s, height: s)
        let off = CGPoint(x: (size.width - shown.width) / 2, y: (size.height - shown.height) / 2)
        let rect = CGRect(x: off.x + r.minX * shown.width,
                          y: off.y + r.minY * shown.height,
                          width: r.width * shown.width,
                          height: r.height * shown.height)
        // 흔들릴 때 안이 비치지 않도록 조금 더 크게 (안쪽 모델은 상자가 딱 맞아서 더 넉넉하게)
        let grow: CGFloat = CameraModel.usesBowlModel ? 0.14 : 0.06
        return rect.insetBy(dx: -rect.width * grow, dy: -rect.height * grow)
    }
}

struct StatusBanner: View {
    let verdict: Verdict
    let flash: Bool

    var body: some View {
        Group {
            switch verdict {
            case .searching:
                small("변기를 비춰 주세요", "가운데는 미리 가려 놨어요")
            case .lidClosed:
                small("뚜껑이 닫혀 있어요", "열어도 안쪽은 가려져요")
            case .checking:
                small("확인 중…", "그대로 비추고 있어 주세요")
            case .safe:
                Text("SAFE")
                    .font(.system(size: 64, weight: .black))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(.green, in: RoundedRectangle(cornerRadius: 20))
            case .caution(let reason):
                VStack(spacing: 4) {
                    Text("CAUTION")
                        .font(.system(size: 48, weight: .black))
                        .foregroundStyle(.black)
                    Text(reason.hint)
                        .font(.headline)
                        .foregroundStyle(.black.opacity(0.8))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(.orange, in: RoundedRectangle(cornerRadius: 20))
            case .warning:
                Text("WARNING!!!!!!!!")
                    .font(.system(size: 44, weight: .black))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .foregroundStyle(flash ? .white : .yellow)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(flash ? Color.red : Color.red.opacity(0.7), in: RoundedRectangle(cornerRadius: 20))
            }
        }
    }

    private func small(_ title: String, _ sub: String) -> some View {
        VStack(spacing: 4) {
            Text(title).font(.title2.bold())
            Text(sub).font(.callout).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 20))
    }
}

/// 빙글빙글 도는 무지개 가림막 (완전히 불투명)
struct RainbowMask: View {
    @State private var spin = false

    var body: some View {
        Ellipse()
            .fill(AngularGradient(colors: [.red, .orange, .yellow, .green, .cyan, .blue, .purple, .red],
                                  center: .center))
            .rotationEffect(.degrees(spin ? 360 : 0))
            .overlay(Ellipse().stroke(.white, lineWidth: 4))
            .shadow(radius: 8)
            .onAppear {
                withAnimation(.linear(duration: 4).repeatForever(autoreverses: false)) { spin = true }
            }
    }
}

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
    }

    func makeUIView(context: Context) -> PreviewView {
        let v = PreviewView()
        v.backgroundColor = .black
        v.previewLayer.session = session
        v.previewLayer.videoGravity = .resizeAspectFill
        return v
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        if let conn = uiView.previewLayer.connection, conn.isVideoRotationAngleSupported(90) {
            conn.videoRotationAngle = 90
        }
    }
}
