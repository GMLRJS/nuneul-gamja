import SwiftUI

/// 빙글빙글 도는 무지개 가림막. 안쪽이 비치면 안 되므로 완전히 불투명하다.
struct RainbowMask: View {
    @State private var isSpinning = false

    var body: some View {
        Ellipse()
            .fill(AngularGradient(colors: [.red, .orange, .yellow, .green, .cyan, .blue, .purple, .red],
                                  center: .center))
            .rotationEffect(.degrees(isSpinning ? 360 : 0))
            .overlay(Ellipse().stroke(.white, lineWidth: 4))
            .shadow(radius: 8)
            .onAppear {
                withAnimation(.linear(duration: 4).repeatForever(autoreverses: false)) { isSpinning = true }
            }
    }
}
