import SwiftUI

/// 확인 탭: 변기 안쪽을 가린 카메라 화면과 판정
struct CheckView: View {
    @StateObject private var camera = CameraModel()
    /// SAFE일 때 [안쪽 보기]로 가림막을 걷었는지
    @State private var isRevealed = false
    @State private var isFlashing = false
    /// 다른 탭에 있을 때 진동이 울리지 않게 한다.
    @State private var isVisible = false
    private let alarm = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { screen in
            ZStack {
                CameraPreview(session: camera.session)
                    .ignoresSafeArea()

                if !(isRevealed && camera.verdict == .safe) {
                    mask(in: screen.size)
                }
                if camera.verdict == .warning {
                    Rectangle()
                        .strokeBorder(Color.red, lineWidth: 18)
                        .opacity(isFlashing ? 1 : 0.25)
                        .ignoresSafeArea()
                }

                VStack {
                    StatusBanner(verdict: camera.verdict, isFlashing: isFlashing)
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
        .onAppear {
            isVisible = true
            camera.start()
        }
        .onDisappear {
            isVisible = false
            camera.stop()
            isRevealed = false
            isFlashing = false
        }
        .onChange(of: camera.verdict) { old, new in verdictChanged(from: old, to: new) }
        .onReceive(alarm) { _ in flashWarning() }
    }

    // MARK: - 알림

    private func verdictChanged(from old: Verdict, to new: Verdict) {
        if new != .safe { isRevealed = false }
        guard isVisible else { return }
        if new == .safe {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        } else if new.isCaution, !old.isCaution {
            UINotificationFeedbackGenerator().notificationOccurred(.warning)
        }
    }

    private func flashWarning() {
        guard isVisible, camera.verdict == .warning else {
            isFlashing = false
            return
        }
        isFlashing.toggle()
        if isFlashing { UINotificationFeedbackGenerator().notificationOccurred(.error) }
    }

    // MARK: - 가림막

    private func mask(in screen: CGSize) -> some View {
        let frame = maskFrame(in: screen)
        return RainbowMask()
            .frame(width: frame.width, height: frame.height)
            .position(x: frame.midX, y: frame.midY)
            .animation(.easeOut(duration: 0.12), value: frame)
    }

    private func maskFrame(in screen: CGSize) -> CGRect {
        // 아직 못 찾았으면 안 가려지는 일이 없게 화면 가운데를 크게 가린다.
        guard let box = camera.toiletBox else {
            return CGRect(x: screen.width * 0.12, y: screen.height * 0.28,
                          width: screen.width * 0.76, height: screen.height * 0.44)
        }

        // 미리보기는 화면을 꽉 채우느라 가장자리가 잘리므로 가림막도 같은 식으로 옮긴다.
        let height = max(screen.width / camera.imageAspect, screen.height)
        let width = camera.imageAspect * height
        let mask = box.maskRect
        let frame = CGRect(x: (screen.width - width) / 2 + mask.minX * width,
                           y: (screen.height - height) / 2 + mask.minY * height,
                           width: mask.width * width,
                           height: mask.height * height)
        return frame.insetBy(dx: -frame.width * box.maskMargin, dy: -frame.height * box.maskMargin)
    }

    // MARK: - 아래쪽 버튼과 안내

    @ViewBuilder private var bottomPanel: some View {
        switch camera.verdict {
        case .safe:
            Button {
                isRevealed.toggle()
            } label: {
                Label(isRevealed ? "다시 가리기" : "안쪽 보기", systemImage: isRevealed ? "eye.slash" : "eye")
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
}
