// 변기 안쪽(bowl) 찾기 모델 학습.
// 사용: swift train.swift [반복횟수]   (기본 2000)
// 입력: frames/annotations.json (label.py 가 만든 것) + frames/*.jpg
// 출력: ToiletBowl.mlmodel  →  ../ToiletSafe/ 에 복사해서 앱에 넣는다.
import CreateML
import Foundation

let here = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let frames = here.appendingPathComponent("frames")
let iterations = CommandLine.arguments.count > 1 ? Int(CommandLine.arguments[1]) ?? 2000 : 2000

// 같은 장소에서 나온 사진끼리는 비슷해서, 검증은 "학습에 안 쓴 장소"로 해야 정직하다.
// 사진 이름 = <장소>_<번호>_0001.jpg → 장소 5곳 중 1곳꼴을 검증용으로 뺀다 (장소가 3곳 미만이면 자동 분리).
struct Item: Codable { let image: String; let annotations: [Ann] }
struct Ann: Codable { let label: String; let coordinates: [String: Double] }
let all = try JSONDecoder().decode([Item].self, from: Data(contentsOf: frames.appendingPathComponent("annotations.json")))
// 장소 = 이름의 첫 "_" 앞 (집_1_0001.jpg → 집). 같은 장소 영상끼리는 비슷하니 장소 단위로 나눈다.
func video(_ name: String) -> String { String(name[..<(name.firstIndex(of: "_") ?? name.endIndex)]) }
let videos = Array(Set(all.map { video($0.image) })).sorted()
let valVideos = Set(videos.count >= 3 ? stride(from: 2, to: videos.count, by: 5).map { videos[$0] } : [])

func makeDir(_ name: String, _ items: [Item]) throws -> URL {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("toiletbowl_\(name)")
    try? FileManager.default.removeItem(at: dir)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    // Create ML은 한글 경로로 걸린 링크를 못 읽어서(빈 데이터 오류) 임시 폴더에 img00001.jpg 식으로 복사해 넘긴다.
    var renamed: [Item] = []
    for (i, it) in items.enumerated() {
        let safe = String(format: "img%05d.jpg", i + 1)
        try FileManager.default.copyItem(at: frames.appendingPathComponent(it.image),
                                         to: dir.appendingPathComponent(safe))
        renamed.append(Item(image: safe, annotations: it.annotations))
    }
    try JSONEncoder().encode(renamed).write(to: dir.appendingPathComponent("annotations.json"))
    return dir
}
let trainItems = all.filter { !valVideos.contains(video($0.image)) }
let valItems = all.filter { valVideos.contains(video($0.image)) }
print("장소 \(videos.count)곳 · 학습 사진 \(trainItems.count)장 · 검증 사진 \(valItems.count)장 (검증 장소: \(valVideos.sorted().joined(separator: ", ")))")

let data = MLObjectDetector.DataSource.directoryWithImagesAndJsonAnnotation(at: try makeDir("train", trainItems))
let validation: MLObjectDetector.ModelParameters.ValidationData = valItems.isEmpty
    ? .split(strategy: .automatic)
    : .dataSource(.directoryWithImagesAndJsonAnnotation(at: try makeDir("val", valItems)))
let params = MLObjectDetector.ModelParameters(
    validation: validation,
    maxIterations: iterations,
    algorithm: .transferLearning(.objectPrint(revision: 1))
)

print("학습 시작 (반복 \(iterations)번)")
let start = Date()
let model = try MLObjectDetector(trainingData: data, parameters: params,
                                 annotationType: .boundingBox(units: .pixel, origin: .topLeft, anchor: .center))
print(String(format: "학습 끝: %.0f초", Date().timeIntervalSince(start)))

let t = model.trainingMetrics, v = model.validationMetrics
print("학습 정답률(mAP50): \(String(format: "%.1f%%", t.meanAveragePrecision.IoU50 * 100))")
print("검증 정답률(mAP50): \(String(format: "%.1f%%", v.meanAveragePrecision.IoU50 * 100))  ← 이 숫자가 중요")

let out = here.appendingPathComponent("ToiletBowl.mlmodel")
try model.write(to: out, metadata: MLModelMetadata(
    author: "눈을감자", shortDescription: "위에서 내려다본 변기 안쪽(bowl) 찾기", version: "1"))
print("저장: \(out.path)")
