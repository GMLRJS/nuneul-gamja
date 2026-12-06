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
    #if DEBUG
    // 스크린샷용: 실행 옵션 -shotTab 1 이면 소리 탭으로 시작
    @State private var tab = UserDefaults.standard.integer(forKey: "shotTab")
    #else
    @State private var tab = 0
    #endif

    // 스크린샷용으로 다른 탭에서 시작하면 카메라(권한 창)를 켜지 않음
    @ViewBuilder var check: some View {
        #if DEBUG
        if UserDefaults.standard.integer(forKey: "shotTab") != 0 { Color.black } else { CheckView() }
        #else
        CheckView()
        #endif
    }

    var body: some View {
        TabView(selection: $tab) {
            check
                .tabItem { Label("확인", systemImage: "eye.slash") }.tag(0)
            SoundView()
                .tabItem { Label("소리", systemImage: "speaker.wave.2.fill") }.tag(1)
            ReadView()
                .tabItem { Label("읽을거리", systemImage: "book.closed") }.tag(2)
            GameView()
                .tabItem { Label("게임", systemImage: "gamecontroller.fill") }.tag(3)
        }
        .tint(.white)
        .preferredColorScheme(.dark)
    }
}
