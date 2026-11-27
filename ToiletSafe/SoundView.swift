import AVFoundation
import SwiftUI

final class SoundPlayer: ObservableObject {
    @Published var waterOn = false
    private var water: AVAudioPlayer?
    private var cough: AVAudioPlayer?

    init() {
        // 무음 모드여도 소리가 나고, 화면이 꺼져도 물소리가 계속 나게
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    func toggleWater() {
        if waterOn {
            water?.stop()
            waterOn = false
            return
        }
        if water == nil, let url = Bundle.main.url(forResource: "water", withExtension: "m4a") {
            water = try? AVAudioPlayer(contentsOf: url)
            water?.numberOfLoops = -1
        }
        water?.currentTime = 0
        water?.play()
        waterOn = true
    }

    func playCough(_ name: String) {
        guard let url = Bundle.main.url(forResource: name, withExtension: "m4a") else { return }
        cough = try? AVAudioPlayer(contentsOf: url)
        cough?.play()
    }
}

struct SoundView: View {
    @StateObject private var player = SoundPlayer()

    var body: some View {
        VStack(spacing: 16) {
            Text("소리")
                .font(.largeTitle.bold())
                .frame(maxWidth: .infinity, alignment: .leading)

            Button {
                player.toggleWater()
            } label: {
                BigButton(emoji: "🚿",
                          title: player.waterOn ? "물소리 끄기" : "물소리 켜기",
                          sub: player.waterOn ? "계속 나오는 중" : "누르면 계속 나와요",
                          color: player.waterOn ? .blue : .blue.opacity(0.35))
            }

            HStack(spacing: 16) {
                Button { player.playCough("cough_man") } label: {
                    BigButton(emoji: "👨", title: "어흠!", sub: "아저씨 헛기침", color: .orange.opacity(0.45))
                }
                Button { player.playCough("cough_woman") } label: {
                    BigButton(emoji: "👩", title: "어흠!", sub: "아줌마 헛기침", color: .pink.opacity(0.45))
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

struct BigButton: View {
    let emoji: String
    let title: String
    let sub: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Text(emoji).font(.system(size: 54))
            Text(title).font(.title2.bold())
            Text(sub).font(.callout).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 180)
        .background(color, in: RoundedRectangle(cornerRadius: 24))
    }
}
