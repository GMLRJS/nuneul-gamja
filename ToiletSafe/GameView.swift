import SwiftUI

/// 게임 탭: 게임 목록. 최고 기록은 폰에만 저장
enum MiniGame: Int, CaseIterable, Identifiable {
    case stall = 1, knock, shooter
    var id: Int { rawValue }

    var emoji: String {
        switch self {
        case .stall: return "🚪"
        case .knock: return "✊"
        case .shooter: return "🎯"
        }
    }
    var title: String {
        switch self {
        case .stall: return "칸 고르기"
        case .knock: return "노크 대답"
        case .shooter: return "명사수"
        }
    }
    var sub: String {
        switch self {
        case .stall: return "테러 칸을 피해 문을 열어요"
        case .knock: return "들은 박자 그대로 두드려요"
        case .shooter: return "소변기 안 파리를 다 맞혀요"
        }
    }
    var color: Color {
        switch self {
        case .stall: return .blue.opacity(0.35)
        case .knock: return .orange.opacity(0.4)
        case .shooter: return .yellow.opacity(0.32)
        }
    }
}

struct GameView: View {
    @AppStorage("gameBest") private var stallBest = 0
    @AppStorage("knockBest") private var knockBest = 0
    @AppStorage("shooterBest") private var shooterBest = 0
    #if DEBUG
    // 스크린샷·시험용: -shotGame 1~3 이면 그 게임으로 바로 들어감
    @State private var path = MiniGame(rawValue: UserDefaults.standard.integer(forKey: "shotGame")).map { [$0] } ?? []
    #else
    @State private var path: [MiniGame] = []
    #endif

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 14) {
                    Text("게임")
                        .font(.largeTitle.bold())
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(MiniGame.allCases) { game in
                        NavigationLink(value: game) { row(game) }
                    }
                }
                .padding()
                .buttonStyle(.plain)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: MiniGame.self) { game in
                Group {
                    switch game {
                    case .stall: StallGameView()
                    case .knock: KnockGameView()
                    case .shooter: ShooterGameView()
                    }
                }
                .navigationBarTitleDisplayMode(.inline)
                .toolbar(.visible, for: .navigationBar)
            }
            .navigationTitle("게임")
        }
    }

    private func row(_ game: MiniGame) -> some View {
        HStack(spacing: 16) {
            Text(game.emoji).font(.system(size: 46))
            VStack(alignment: .leading, spacing: 4) {
                Text(game.title).font(.title2.bold())
                Text(game.sub).font(.callout).foregroundStyle(.secondary)
                Text(record(game)).font(.footnote.bold())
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

    private func record(_ game: MiniGame) -> String {
        switch game {
        case .stall: return "최고 \(stallBest)칸"
        case .knock: return "최고 \(knockBest)번"
        case .shooter: return "최고 \(shooterBest)단계"
        }
    }
}

// MARK: - 새 게임들이 같이 쓰는 조각

struct GameHeader: View {
    let title: String
    let score: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.largeTitle.bold())
            Text(score).font(.headline).foregroundStyle(.secondary).monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct GameBanner: View {
    enum Kind { case info, safe, warning }
    let kind: Kind
    var title = ""
    var sub = ""

    var body: some View {
        Group {
            switch kind {
            case .info:
                VStack(spacing: 4) {
                    Text(title).font(.title2.bold())
                    Text(sub).font(.callout).foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
            case .safe:
                Text("SAFE").font(.system(size: 52, weight: .black)).foregroundStyle(.black)
            case .warning:
                Text("WARNING!!!!!!!!").font(.system(size: 44, weight: .black)).foregroundStyle(.yellow)
            }
        }
        .minimumScaleFactor(0.5)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(kind == .info ? Color.white.opacity(0.08) : kind == .safe ? .green : .red,
                    in: RoundedRectangle(cornerRadius: 20))
    }
}

struct GameButton: View {
    let title: String
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.title3.bold())
                .frame(maxWidth: .infinity)
                .padding()
                .background(.green, in: RoundedRectangle(cornerRadius: 16))
                .foregroundStyle(.black)
        }
    }
}
