// 학습한 ToiletBowl 모델을 frames/ 사진에 돌려 본다. 사용: swift predict.swift
// 결과: frames 이름, 찾은 상자(왼쪽 위 기준 0~1), 자신감 → predictions.json
import CoreML
import Foundation
import Vision

let here = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
let compiled = try MLModel.compileModel(at: here.appendingPathComponent("ToiletBowl.mlmodel"))
let model = try VNCoreMLModel(for: MLModel(contentsOf: compiled))
let files = try FileManager.default.contentsOfDirectory(atPath: here.appendingPathComponent("frames").path)
    .filter { $0.hasSuffix(".jpg") }.sorted()
var out: [[String: Any]] = []
for f in files {
    let req = VNCoreMLRequest(model: model); req.imageCropAndScaleOption = .scaleFill
    try VNImageRequestHandler(url: here.appendingPathComponent("frames/\(f)")).perform([req])
    let best = (req.results as? [VNRecognizedObjectObservation] ?? []).max { $0.confidence < $1.confidence }
    var row: [String: Any] = ["image": f]
    if let b = best {
        let r = b.boundingBox
        row["box"] = [r.minX, 1 - r.maxY, r.width, r.height]; row["conf"] = b.confidence
    }
    out.append(row)
}
try JSONSerialization.data(withJSONObject: out, options: .prettyPrinted).write(to: here.appendingPathComponent("predictions.json"))
print("사진 \(files.count)장 → predictions.json")
