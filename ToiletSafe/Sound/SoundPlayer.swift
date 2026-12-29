import AVFoundation

/// 물소리와 헛기침을 튼다.
final class SoundPlayer: ObservableObject {
    @Published private(set) var isWaterOn = false
    private var water: AVAudioPlayer?
    private var cough: AVAudioPlayer?

    init() {
        // 무음 모드에서도 들리고, 화면이 꺼져도 물소리가 이어지게 한다.
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        try? AVAudioSession.sharedInstance().setActive(true)
    }

    func toggleWater() {
        if isWaterOn {
            water?.stop()
        } else {
            if water == nil {
                water = player(for: "water")
                water?.numberOfLoops = -1
            }
            water?.currentTime = 0
            water?.play()
        }
        isWaterOn.toggle()
    }

    func playCough(_ name: String) {
        cough = player(for: name)
        cough?.play()
    }

    private func player(for name: String) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "m4a") else { return nil }
        return try? AVAudioPlayer(contentsOf: url)
    }
}
