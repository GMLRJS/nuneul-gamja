import SwiftUI

/// 확인 화면 위쪽의 판정 표시
struct StatusBanner: View {
    let verdict: Verdict
    /// WARNING이 깜빡일 때 밝은 쪽인지
    let isFlashing: Bool

    var body: some View {
        switch verdict {
        case .searching: guide("변기를 비춰 주세요", "가운데는 미리 가려 놨어요")
        case .lidClosed: guide("뚜껑이 닫혀 있어요", "열어도 안쪽은 가려져요")
        case .checking: guide("확인 중…", "그대로 비추고 있어 주세요")
        case .safe: safe
        case .caution(let reason): caution(reason)
        case .warning: warning
        }
    }

    private func guide(_ title: String, _ detail: String) -> some View {
        VStack(spacing: 4) {
            Text(title).font(.title2.bold())
            Text(detail).font(.callout).foregroundStyle(.secondary)
        }
        .modifier(BannerBackground(color: .black.opacity(0.7)))
    }

    private var safe: some View {
        Text("SAFE")
            .font(.system(size: 64, weight: .black))
            .foregroundStyle(.black)
            .modifier(BannerBackground(color: .green))
    }

    private func caution(_ reason: CautionReason) -> some View {
        VStack(spacing: 4) {
            Text("CAUTION")
                .font(.system(size: 48, weight: .black))
                .foregroundStyle(.black)
            Text(reason.hint)
                .font(.headline)
                .foregroundStyle(.black.opacity(0.8))
        }
        .modifier(BannerBackground(color: .orange))
    }

    private var warning: some View {
        Text("WARNING!!!!!!!!")
            .font(.system(size: 44, weight: .black))
            .minimumScaleFactor(0.5)
            .lineLimit(1)
            .foregroundStyle(isFlashing ? .white : .yellow)
            .modifier(BannerBackground(color: isFlashing ? .red : .red.opacity(0.7)))
    }
}

private struct BannerBackground: ViewModifier {
    let color: Color

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(color, in: RoundedRectangle(cornerRadius: 20))
    }
}
