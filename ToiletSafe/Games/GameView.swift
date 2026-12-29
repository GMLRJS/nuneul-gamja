import SwiftUI

/// 게임 탭: 게임 목록
struct GameView: View {
    @State private var path = LaunchOptions.game.map { [$0] } ?? []

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 14) {
                    Text("게임")
                        .font(.largeTitle.bold())
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(MiniGame.allCases) { game in
                        NavigationLink(value: game) { GameRow(game: game) }
                    }
                }
                .padding()
                .buttonStyle(.plain)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: MiniGame.self) { game in
                screen(for: game)
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar(.visible, for: .navigationBar)
            }
            .navigationTitle("게임")
        }
    }

    @ViewBuilder private func screen(for game: MiniGame) -> some View {
        switch game {
        case .stall: StallGameView()
        case .knock: KnockGameView()
        case .shooter: ShooterGameView()
        }
    }
}

private struct GameRow: View {
    let game: MiniGame
    @AppStorage private var best: Int

    init(game: MiniGame) {
        self.game = game
        _best = AppStorage(wrappedValue: 0, game.bestKey)
    }

    var body: some View {
        HStack(spacing: 16) {
            Text(game.emoji).font(.system(size: 46))
            VStack(alignment: .leading, spacing: 4) {
                Text(game.title).font(.title2.bold())
                Text(game.detail).font(.callout).foregroundStyle(.secondary)
                Text("최고 \(best)\(game.recordUnit)").font(.footnote.bold())
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.leading)
        .padding(18)
        .frame(maxWidth: .infinity, minHeight: 124)
        .background(game.color, in: RoundedRectangle(cornerRadius: 24))
        .contentShape(Rectangle())
    }
}
