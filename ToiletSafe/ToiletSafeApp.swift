import SwiftUI

@main
struct ToiletSafeApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

struct RootView: View {
    var body: some View {
        TabView {
            CheckView()
                .tabItem { Label("확인", systemImage: "eye.slash") }
            SoundView()
                .tabItem { Label("소리", systemImage: "speaker.wave.2.fill") }
        }
        .tint(.white)
        .preferredColorScheme(.dark)
    }
}
