import SwiftUI

/// 소리 탭: 볼일 보는 소리를 가려 줄 물소리, 노크를 대신할 헛기침
struct SoundView: View {
    @StateObject private var player = SoundPlayer()

    var body: some View {
        VStack(spacing: 16) {
            Text("소리")
                .font(.largeTitle.bold())
                .frame(maxWidth: .infinity, alignment: .leading)

            Button { player.toggleWater() } label: {
                SoundButtonLabel(emoji: "🚿",
                                 title: player.isWaterOn ? "물소리 끄기" : "물소리 켜기",
                                 detail: player.isWaterOn ? "계속 나오는 중" : "누르면 계속 나와요",
                                 color: player.isWaterOn ? .blue : .blue.opacity(0.35))
            }

            HStack(spacing: 16) {
                Button { player.playCough("cough_man") } label: {
                    SoundButtonLabel(emoji: "👨", title: "어흠!", detail: "아저씨 헛기침", color: .orange.opacity(0.45))
                }
                Button { player.playCough("cough_woman") } label: {
                    SoundButtonLabel(emoji: "👩", title: "어흠!", detail: "아줌마 헛기침", color: .pink.opacity(0.45))
                }
            }

            Spacer()
            Text("볼륨 버튼으로 소리 크기를 조절하세요")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding()
        .buttonStyle(.plain)
    }
}

private struct SoundButtonLabel: View {
    let emoji: String
    let title: String
    let detail: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Text(emoji).font(.system(size: 54))
            Text(title).font(.title2.bold())
            Text(detail).font(.callout).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 180)
        .background(color, in: RoundedRectangle(cornerRadius: 24))
    }
}
