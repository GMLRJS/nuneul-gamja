import SwiftUI

// 게임들이 같이 쓰는 색과 조각

extension Color {
    /// 그림의 테두리
    static let ink = Color(red: 0.11, green: 0.10, blue: 0.14)
    static let stallDoor = Color(red: 0.50, green: 0.65, blue: 0.79)
    static let stallInside = Color(red: 0.86, green: 0.91, blue: 0.95)
}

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

/// 게임 위쪽의 안내와 결과
struct GameBanner: View {
    enum Kind {
        case guide(title: String, detail: String)
        case safe
        case warning
    }

    let kind: Kind

    var body: some View {
        content
            .minimumScaleFactor(0.5)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(background, in: RoundedRectangle(cornerRadius: 20))
    }

    @ViewBuilder private var content: some View {
        switch kind {
        case .guide(let title, let detail):
            VStack(spacing: 4) {
                Text(title).font(.title2.bold())
                Text(detail).font(.callout).foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
        case .safe:
            Text("SAFE").font(.system(size: 52, weight: .black)).foregroundStyle(.black)
        case .warning:
            Text("WARNING!!!!!!!!").font(.system(size: 44, weight: .black)).foregroundStyle(.yellow)
        }
    }

    private var background: Color {
        switch kind {
        case .guide: return .white.opacity(0.08)
        case .safe: return .green
        case .warning: return .red
        }
    }
}

/// 게임이 끝난 뒤의 결과와 [다시 하기]
struct GameResult: View {
    let title: String
    let record: String
    let restart: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Text(title).font(.headline)
            Text(record).font(.callout).foregroundStyle(.secondary)
            GameButton(title: "다시 하기", action: restart)
        }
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
