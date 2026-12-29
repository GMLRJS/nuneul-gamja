import SwiftUI

/// 읽을거리 탭: 집 화장실에서 괜히 정독하던 제품 뒷면을 읽는다.
struct ReadView: View {
    private let labels = ProductLabel.all
    @State private var page = LaunchOptions.page ?? Int.random(in: ProductLabel.all.indices)

    var body: some View {
        VStack(spacing: 12) {
            Text("읽을거리")
                .font(.largeTitle.bold())
                .frame(maxWidth: .infinity, alignment: .leading)

            TabView(selection: $page) {
                ForEach(labels.indices, id: \.self) { index in
                    LabelCard(label: labels[index], pageText: "\(index + 1)/\(labels.count)")
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            Text("옆으로 넘기면 다음 제품")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}

private struct LabelCard: View {
    let label: ProductLabel
    let pageText: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("\(label.name) 뒷면 · \(pageText)")
                    .font(.headline.bold())
                    .foregroundStyle(.black)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(label.color, in: Capsule())
                    .frame(maxWidth: .infinity)
                ForEach(label.sections, id: \.title) { section in
                    VStack(alignment: .leading, spacing: 6) {
                        Text("[\(section.title)]").font(.headline.bold())
                        ForEach(section.lines, id: \.self) { Text($0).font(.body) }
                    }
                }
            }
            .foregroundStyle(Color(white: 0.15))
            .padding(22)
        }
        .background(.white, in: RoundedRectangle(cornerRadius: 20))
        .padding(.horizontal, 4)
    }
}
