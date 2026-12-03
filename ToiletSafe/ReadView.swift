import SwiftUI

// 공중화장실엔 샴푸가 없어서: 집 화장실에서 괜히 정독하던 제품 뒷면을 읽는 화면.
// 문구는 특정 브랜드 것이 아니라 흔히 쓰이는 표현으로 직접 씀.
struct ProductLabel: Identifiable {
    let id = UUID()
    let name: String
    let color: Color
    let sections: [(String, [String])]
}

let labels: [ProductLabel] = [
    ProductLabel(name: "샴푸", color: Color(red: 0.62, green: 0.84, blue: 0.78), sections: [
        ("사용법", ["적당량을 손에 덜어 두피를 마사지하듯 거품을 낸 후 미온수로 깨끗이 헹궈냅니다."]),
        ("사용 시 주의사항", ["1. 눈에 들어갔을 때는 즉시 물로 씻어낼 것", "2. 상처가 있는 부위 등에는 사용을 자제할 것", "3. 어린이의 손이 닿지 않는 곳에 보관할 것"]),
        ("보관 방법", ["직사광선을 피하고 서늘한 곳에 보관할 것"]),
        ("전성분", ["정제수, 소듐라우레스설페이트, 코카미도프로필베타인, 글리세린, 소듐클로라이드, 시트릭애씨드, 향료"]),
    ]),
    ProductLabel(name: "린스", color: Color(red: 0.98, green: 0.80, blue: 0.62), sections: [
        ("사용법", ["샴푸 후 물기를 가볍게 짜내고 적당량을 모발 끝 위주로 바른 뒤 1~2분 후 헹궈냅니다."]),
        ("사용 시 주의사항", ["1. 두피에 직접 바르지 말 것", "2. 이상이 있는 경우 사용을 중지하고 전문의와 상담할 것", "3. 눈에 들어갔을 때는 즉시 씻어낼 것"]),
        ("전성분", ["정제수, 세테아릴알코올, 베헨트리모늄클로라이드, 글리세린, 다이메티콘, 향료"]),
    ]),
    ProductLabel(name: "바디워시", color: Color(red: 0.75, green: 0.80, blue: 0.98), sections: [
        ("사용법", ["샤워볼이나 손에 적당량을 덜어 충분히 거품을 낸 후 몸을 부드럽게 마사지하고 물로 헹궈냅니다."]),
        ("사용 시 주의사항", ["1. 사용 중 붉은 반점, 부어오름, 가려움 등이 있으면 사용을 중지할 것", "2. 눈에 들어가지 않도록 주의할 것", "3. 미끄러지지 않도록 바닥에 흘린 거품은 씻어낼 것"]),
        ("전성분", ["정제수, 소듐라우로일메틸이세티오네이트, 코카미도프로필베타인, 글리세린, 부틸렌글라이콜, 향료"]),
    ]),
    ProductLabel(name: "클렌징폼", color: Color(red: 0.98, green: 0.70, blue: 0.78), sections: [
        ("사용법", ["물기 있는 손에 콩알만큼 덜어 풍성하게 거품을 낸 후 얼굴 전체를 부드럽게 문지르고 미온수로 헹궈냅니다."]),
        ("사용 시 주의사항", ["1. 눈가와 입가는 피해서 사용할 것", "2. 하루 두 번 이상 사용하지 말 것", "3. 직사광선을 피해서 보관할 것"]),
        ("전성분", ["정제수, 미리스틱애씨드, 스테아릭애씨드, 포타슘하이드록사이드, 글리세린, 라우릭애씨드"]),
    ]),
    ProductLabel(name: "치약", color: Color(red: 0.55, green: 0.78, blue: 0.95), sections: [
        ("용법·용량", ["칫솔에 적당량을 묻혀 하루 3회, 식후 3분 이내에 3분 이상 닦습니다."]),
        ("사용상의 주의사항", ["1. 6세 이하의 어린이는 사용량을 완두콩 크기로 할 것", "2. 삼키지 않도록 주의할 것", "3. 이상이 있으면 치과의사와 상의할 것"]),
        ("성분", ["불화나트륨, 함수규산, 솔비톨액, 정제수, 라우릴황산나트륨, 향료"]),
    ]),
    ProductLabel(name: "핸드워시", color: Color(red: 0.70, green: 0.90, blue: 0.70), sections: [
        ("사용법", ["손에 물을 묻힌 후 펌프를 1~2회 눌러 거품을 내고, 손바닥·손등·손가락 사이·손톱 밑까지 30초 이상 문지른 뒤 헹궈냅니다."]),
        ("사용 시 주의사항", ["1. 눈에 들어가지 않도록 할 것", "2. 영유아의 손이 닿지 않는 곳에 보관할 것"]),
        ("전성분", ["정제수, 소듐라우레스설페이트, 코카마이드디이에이, 글리세린, 소듐벤조에이트, 향료"]),
    ]),
    ProductLabel(name: "바디로션", color: Color(red: 0.96, green: 0.88, blue: 0.70), sections: [
        ("사용법", ["샤워 후 물기가 살짝 남아 있을 때 적당량을 덜어 건조한 부위 위주로 골고루 펴 바릅니다."]),
        ("사용 시 주의사항", ["1. 상처가 있는 부위에는 사용을 자제할 것", "2. 사용 후 직사광선에 의해 이상이 있으면 사용을 중지할 것"]),
        ("전성분", ["정제수, 글리세린, 미네랄오일, 세틸알코올, 스테아릭애씨드, 다이메티콘, 향료"]),
    ]),
    ProductLabel(name: "헤어 트리트먼트", color: Color(red: 0.82, green: 0.72, blue: 0.95), sections: [
        ("사용법", ["샴푸 후 모발에 골고루 바르고 3~5분간 기다린 뒤 깨끗이 헹궈냅니다. 주 2~3회 사용을 권장합니다."]),
        ("사용 시 주의사항", ["1. 두피에 직접 닿지 않게 할 것", "2. 눈에 들어갔을 때는 즉시 씻어낼 것"]),
        ("전성분", ["정제수, 세테아릴알코올, 사이클로펜타실록산, 베헨트리모늄클로라이드, 판테놀, 향료"]),
    ]),
    ProductLabel(name: "섬유유연제", color: Color(red: 0.70, green: 0.88, blue: 0.95), sections: [
        ("사용법", ["세탁기의 마지막 헹굼 단계에 표준 사용량(세탁물 4kg 기준 30mL)을 넣습니다."]),
        ("사용상의 주의사항", ["1. 원액이 직접 섬유에 닿지 않게 할 것", "2. 다른 제품과 섞어 쓰지 말 것", "3. 어린이 손이 닿지 않는 곳에 보관할 것"]),
        ("성분", ["양이온계면활성제, 향료, 보존제, 색소, 정제수"]),
    ]),
    ProductLabel(name: "주방세제", color: Color(red: 0.95, green: 0.95, blue: 0.62), sections: [
        ("사용법", ["물 1L에 1.5mL의 비율로 희석하여 사용합니다. 사용 후에는 흐르는 물에 충분히 헹굽니다."]),
        ("사용상의 주의사항", ["1. 용도 외에 사용하지 말 것", "2. 피부가 약한 사람은 고무장갑을 사용할 것", "3. 눈에 들어갔을 때는 문지르지 말고 즉시 물로 씻어낼 것"]),
        ("성분", ["음이온계면활성제, 비이온계면활성제, 정제수, 보존제"]),
    ]),
    ProductLabel(name: "물티슈", color: Color(red: 0.85, green: 0.93, blue: 0.98), sections: [
        ("사용법", ["스티커를 떼고 한 장씩 뽑아 사용한 뒤 스티커를 다시 붙여 건조를 막습니다."]),
        ("사용상의 주의사항", ["1. 변기에 버리지 말 것", "2. 사용 후 이상이 있으면 사용을 중지할 것", "3. 직사광선과 고온을 피할 것"]),
        ("성분", ["부직포, 정제수, 프로필렌글라이콜, 소듐벤조에이트"]),
    ]),
    ProductLabel(name: "선크림", color: Color(red: 0.99, green: 0.82, blue: 0.50), sections: [
        ("사용법", ["외출 15~30분 전 적당량을 얼굴과 목에 골고루 펴 바르고, 2~3시간마다 덧발라 줍니다."]),
        ("사용 시 주의사항", ["1. 눈 주위를 피하여 사용할 것", "2. 사용 후 이상이 있으면 전문의와 상담할 것", "3. 고온 또는 저온의 장소를 피할 것"]),
        ("전성분", ["정제수, 에칠헥실메톡시신나메이트, 징크옥사이드, 사이클로펜타실록산, 글리세린, 부틸렌글라이콜"]),
    ]),
]

struct ReadView: View {
    @State private var page = Int.random(in: 0..<labels.count)

    var body: some View {
        VStack(spacing: 12) {
            Text("읽을거리")
                .font(.largeTitle.bold())
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("공중화장실엔 샴푸가 없어서")
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

            TabView(selection: $page) {
                ForEach(labels.indices, id: \.self) { i in
                    LabelCard(label: labels[i], index: i).tag(i)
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

struct LabelCard: View {
    let label: ProductLabel
    let index: Int

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("\(label.name) 뒷면 · \(index + 1)/\(labels.count)")
                    .font(.headline.bold())
                    .foregroundStyle(.black)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(label.color, in: Capsule())
                    .frame(maxWidth: .infinity)
                ForEach(label.sections, id: \.0) { title, lines in
                    VStack(alignment: .leading, spacing: 6) {
                        Text("[\(title)]").font(.headline.bold())
                        ForEach(lines, id: \.self) { Text($0).font(.body) }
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
