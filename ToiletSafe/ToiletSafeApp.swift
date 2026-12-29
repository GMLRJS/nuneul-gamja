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
    @State private var tab = LaunchOptions.tab

    var body: some View {
        TabView(selection: $tab) {
            checkTab
                .tabItem { Label("확인", systemImage: "eye.slash") }
                .tag(0)
            SoundView()
                .tabItem { Label("소리", systemImage: "speaker.wave.2.fill") }
                .tag(1)
            ReadView()
                .tabItem { Label("읽을거리", systemImage: "book.closed") }
                .tag(2)
            GameView()
                .tabItem { Label("게임", systemImage: "gamecontroller.fill") }
                .tag(3)
        }
        .tint(.white)
        .preferredColorScheme(.dark)
    }

    @ViewBuilder private var checkTab: some View {
        if LaunchOptions.tab == 0 {
            CheckView()
        } else {
            Color.black
        }
    }
}
