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
            ReadView()
                .tabItem { Label("읽을거리", systemImage: "book.closed") }
        }
        .tint(.white)
        .preferredColorScheme(.dark)
    }
}
