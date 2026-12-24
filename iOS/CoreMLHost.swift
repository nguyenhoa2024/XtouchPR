#if os(iOS)
import CoreImage
import CoreML
import CoreVideo
import Foundation
import UIKit
import Vision

// Phần iOS của coreml.* (Lua/handbook/coreml.lua). Hợp đồng C ở iOS/ModelBridge.h: mọi hàm chạy trên luồng riêng của engine, không bao giờ trên main.
// Chỉ dùng CoreML và Vision công khai. Chưa chạy trên máy thật.

private struct ModelFailure: LocalizedError { let text: String; init(_ t: String) { text = t }; var errorDescription: String? { text } }

private final class LoadedModel {
    let url: URL, model: MLModel, vision: VNCoreMLModel?, crop: VNImageCropAndScaleOption
    /// True when the model may use the GPU or the neural engine.
    let fast: Bool
    private let lock = NSLock()
    private var slow: LoadedModel?
    init(_ url: URL, units: MLComputeUnits, vision: Bool, crop: VNImageCropAndScaleOption) throws {
        self.url = url
        self.crop = crop
        func load(_ u: MLComputeUnits) throws -> (MLModel, VNCoreMLModel?) {
            let c = MLModelConfiguration()
            c.computeUnits = u
            let m = try MLModel(contentsOf: url, configuration: c)
            return (m, vision ? try VNCoreMLModel(for: m) : nil)
        }
        // Measured on the phone (iOS 15.8): every neural network failed here with "Error in declaring network." unless it was asked for the CPU alone.
        // Which units compute is a wish, not a condition: without the GPU the CPU does the work.
        do { (model, self.vision) = try load(units); fast = units != .cpuOnly }
        catch { guard units != .cpuOnly, let m = try? load(.cpuOnly) else { throw error }; (model, self.vision) = m; fast = false }
    }
    /// Bản chỉ dùng CPU cho những lần gọi có uses_cpu_only: nạp khi cần, giữ lại dùng tiếp.
    func onCPU() throws -> LoadedModel {
        if !fast { return self }
        lock.lock(); defer { lock.unlock() }
        if let slow { return slow }
        let made = try LoadedModel(url, units: .cpuOnly, vision: vision != nil, crop: crop)
        slow = made
        return made
    }
    /// Work that fails on the GPU (the system refuses it to an application in the background) is done once more on the CPU; the first reason is the one reported.
    func attempt<T>(_ work: (LoadedModel) throws -> T) throws -> T {
        do { return try work(self) } catch { guard fast, let cpu = try? onCPU(), let r = try? work(cpu) else { throw error }; return r }
    }
}

private enum ModelStore {
    private static let lock = NSLock()
    private static var models: [Int64: LoadedModel] = [:]
    private static var last: Int64 = 0
    static func add(_ m: LoadedModel) -> Int64 { lock.lock(); defer { lock.unlock() }; last += 1; models[last] = m; return last }
    static func get(_ id: Int64) -> LoadedModel? { lock.lock(); defer { lock.unlock() }; return models[id] }
    static func drop(_ id: Int64) { lock.lock(); let old = models.removeValue(forKey: id); lock.unlock(); _ = old }     // giải phóng ngoài khoá
}

private func report(_ error: Error, _ err: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) { err?.pointee = strdup(error.localizedDescription) }
private func units(_ name: String) throws -> MLComputeUnits {
    switch name {
    case "cpu_only", "cpu": return .cpuOnly
    case "cpu_and_gpu", "gpu": return .cpuAndGPU
    case "cpu_and_neural_engine", "ane", "neural_engine":
        guard #available(iOS 16.0, *) else { throw ModelFailure("field `compute_units` value `\(name == "neural_engine" ? name : "cpu_and_neural_engine")` requires iOS 16+") }
        return .cpuAndNeuralEngine
    default: return .all
    }
}

@_cdecl("moc_host_ml_compile")
func moc_host_ml_compile(_ path: UnsafePointer<CChar>?, _ out: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?, _ err: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 {
    guard let path else { return 1 }
    return autoreleasepool {
        do {
            let made = try MLModel.compileModel(at: URL(fileURLWithPath: String(cString: path)))
            out?.pointee = strdup(made.path)
            return 0
        } catch { report(error, err); return 1 }
    }
}

@_cdecl("moc_host_ml_open")
func moc_host_ml_open(_ path: UnsafePointer<CChar>?, _ unit: UnsafePointer<CChar>?, _ vision: Int32, _ crop: Int32, _ err: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int64 {
    guard let path, let unit else { return 0 }
    return autoreleasepool {
        do {
            guard let how = VNImageCropAndScaleOption(rawValue: UInt(bitPattern: Int(crop))) else { throw ModelFailure("The VNCoreMLTransform request failed") }      // any number opens, Vision refuses it when it runs
            return ModelStore.add(try LoadedModel(URL(fileURLWithPath: String(cString: path)), units: units(String(cString: unit)), vision: vision != 0, crop: how))
        } catch { report(error, err); return 0 }
    }
}

@_cdecl("moc_host_ml_close")
func moc_host_ml_close(_ id: Int64) { autoreleasepool { ModelStore.drop(id) } }

// MARK: - mô tả

private func typeName(_ t: MLFeatureType) -> String {
    switch t {
    case .int64: return "int64"
    case .double: return "double"
    case .string: return "string"
    case .image: return "image"
    case .multiArray: return "multi_array"
    case .dictionary: return "dictionary"
    case .sequence: return "sequence"
    default: return "invalid"
    }
}
/// Mã kiểu của engine: 0 int32, 1 float32, 2 float16, 3 double.
private func elementCode(_ t: MLMultiArrayDataType) -> Int32? {
    switch t {
    case .int32: return 0
    case .float32: return 1
    case .double: return 3
    default:
        if #available(iOS 16.0, *), t == .float16 { return 2 }
        return nil
    }
}
private let elementNames: [Int32: String] = [0: "int32", 1: "float32", 2: "float16", 3: "double"]

@_cdecl("moc_host_ml_info")
func moc_host_ml_info(_ id: Int64, _ json: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 {
    guard let held = ModelStore.get(id) else { return 1 }
    return autoreleasepool {
        let d = held.model.modelDescription
        func list(_ all: [String: MLFeatureDescription]) -> [String: Any] {
            all.mapValues { f in
                var one: [String: Any] = ["type": typeName(f.type), "optional": f.isOptional]
                if let a = f.multiArrayConstraint {
                    one["shape"] = a.shape.map(\.intValue)
                    one["data_type"] = elementCode(a.dataType).flatMap { elementNames[$0] }
                    let c = a.shapeConstraint
                    if c.type == .range || (c.type == .enumerated && c.enumeratedShapes.count > 1) { one["flexible"] = true }      // Core ML checks the size itself
                }
                return one
            }
        }
        var meta: [String: Any] = [:]                                           // under Apple's own names, as the original gives them: MLModelAuthorKey, MLModelCreatorDefinedKey …
        for (key, v) in d.metadata { if v is String || v is [String: String] { meta[key.rawValue] = v } }
        let labels = d.classLabels ?? []
        let root: [String: Any] = ["inputs": list(d.inputDescriptionsByName), "outputs": list(d.outputDescriptionsByName), "metadata": meta, "labels": labels]
        guard let data = try? JSONSerialization.data(withJSONObject: root) else { return 1 }
        json?.pointee = strdup(String(decoding: data, as: UTF8.self))
        return 0
    }
}

// MARK: - suy luận

private func cgImage(_ f: MocFeature) -> CGImage? {
    let w = Int(f.width), h = Int(f.height)
    guard let data = f.data, w > 0, h > 0, let space = CGColorSpace(name: CGColorSpace.sRGB), let provider = CGDataProvider(data: Data(bytes: data, count: w * h * 4) as CFData) else { return nil }
    return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: space,
                   bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.last.rawValue), provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
}
/// Tensor dùng thẳng vùng nhớ của engine (còn sống tới khi suy luận xong), không chép.
private func value(_ f: MocFeature, _ name: String, _ description: MLFeatureDescription?) throws -> MLFeatureValue {
    switch Int(f.kind) {
    case MOC_ML_INT: return description?.type == .double ? MLFeatureValue(double: f.number) : MLFeatureValue(int64: f.integer)
    case MOC_ML_DOUBLE: return MLFeatureValue(double: f.number)
    case MOC_ML_STRING: return MLFeatureValue(string: f.text.map { String(cString: $0) } ?? "")
    case MOC_ML_TENSOR:
        guard let shape = f.shape, let data = f.data else { throw ModelFailure("đầu vào \"\(name)\" không hợp lệ") }
        let n = (0..<Int(f.rank)).map { Int(shape[$0]) }
        var steps = [Int](repeating: 1, count: n.count)
        for i in stride(from: n.count - 2, through: 0, by: -1) { steps[i] = steps[i + 1] * n[i + 1] }
        let type: MLMultiArrayDataType
        switch f.type {
        case 0: type = .int32
        case 1: type = .float32
        case 3: type = .double
        default:
            guard #available(iOS 16.0, *) else { throw ModelFailure("đầu vào \"\(name)\": float16 cần iOS 16") }
            type = .float16
        }
        return MLFeatureValue(multiArray: try MLMultiArray(dataPointer: UnsafeMutableRawPointer(mutating: data), shape: n.map { NSNumber(value: $0) }, dataType: type, strides: steps.map { NSNumber(value: $0) }, deallocator: nil))
    case MOC_ML_IMAGE:
        guard let limits = description?.imageConstraint, let image = cgImage(f) else { throw ModelFailure("đầu vào \"\(name)\" không nhận ảnh") }
        return try MLFeatureValue(cgImage: image, constraint: limits, options: nil)
    case MOC_ML_DICT:
        guard let text = f.text, let o = (try? JSONSerialization.jsonObject(with: Data(String(cString: text).utf8))) as? [String: Any], let items = o["items"] as? [[Any]] else { throw ModelFailure("đầu vào \"\(name)\" không hợp lệ") }
        let whole = o["key"] as? String == "int64"
        var made: [AnyHashable: NSNumber] = [:]
        for item in items where item.count == 2 {
            guard let v = item[1] as? NSNumber else { continue }
            if whole { guard let k = item[0] as? NSNumber else { throw ModelFailure("đầu vào \"\(name)\": khoá phải cùng một kiểu") }; made[k.int64Value] = v }
            else if let k = item[0] as? String { made[k] = v }
        }
        return try MLFeatureValue(dictionary: made)
    default: throw ModelFailure("đầu vào \"\(name)\": kiểu không hỗ trợ")
    }
}

/// JSONSerialization ném ngoại lệ Objective-C (Swift không bắt được, ứng dụng sập) khi gặp NaN hoặc vô cực; mô hình trả NaN là chuyện thường: thay bằng null, lớp Lua đổi lại thành nan.
private func finite(_ o: Any) -> Any {
    switch o {
    case let a as [Any]: return a.map(finite)
    case let d as [String: Any]: return d.mapValues(finite)
    case let n as NSNumber: return n.doubleValue.isFinite ? n : NSNull()
    default: return o
    }
}

private struct Emitter {
    let sink: UnsafeMutableRawPointer, item: Int32
    func send(_ name: String, _ f: MocFeature, _ strides: UnsafePointer<Int64>? = nil) {
        name.withCString { n in var g = f; g.name = n; moc_ml_emit(sink, item, &g, strides) }
    }
    func text(_ name: String, _ kind: Int, _ s: String) { s.withCString { p in var f = MocFeature(); f.kind = Int32(kind); f.text = p; send(name, f) } }
    func json(_ name: String, _ kind: Int, _ o: Any) throws { text(name, kind, String(decoding: try JSONSerialization.data(withJSONObject: finite(o)), as: UTF8.self)) }
    func image(_ name: String, _ buffer: CVPixelBuffer) throws {
        let w = CVPixelBufferGetWidth(buffer), h = CVPixelBufferGetHeight(buffer)
        guard w > 0, h > 0, w <= 32768, h <= 32768, w * h <= 16 << 20, let space = CGColorSpace(name: CGColorSpace.sRGB), let p = malloc(w * h * 4) else { throw ModelFailure("đầu ra \"\(name)\": ảnh quá lớn") }
        defer { free(p) }
        CIContext().render(CIImage(cvPixelBuffer: buffer), toBitmap: p, rowBytes: w * 4, bounds: CGRect(x: 0, y: 0, width: w, height: h), format: .RGBA8, colorSpace: space)
        var f = MocFeature(); f.kind = Int32(MOC_ML_IMAGE); f.width = Int32(w); f.height = Int32(h); f.data = UnsafeRawPointer(p)
        send(name, f)
    }
    func value(_ name: String, _ v: MLFeatureValue) throws {
        var f = MocFeature()
        switch v.type {
        case .int64: f.kind = Int32(MOC_ML_INT); f.integer = v.int64Value; f.number = Double(v.int64Value); send(name, f)
        case .double: f.kind = Int32(MOC_ML_DOUBLE); f.number = v.doubleValue; send(name, f)
        case .string: text(name, Int(MOC_ML_STRING), v.stringValue)
        case .image: if let b = v.imageBufferValue { try image(name, b) }
        case .multiArray:
            guard let a = v.multiArrayValue, let code = elementCode(a.dataType) else { throw ModelFailure("đầu ra \"\(name)\": kiểu phần tử không hỗ trợ") }
            let shape = a.shape.map(\.int64Value), steps = a.strides.map(\.int64Value)
            f.kind = Int32(MOC_ML_TENSOR); f.type = code; f.rank = Int32(shape.count); f.data = UnsafeRawPointer(a.dataPointer)
            shape.withUnsafeBufferPointer { s in f.shape = s.baseAddress; steps.withUnsafeBufferPointer { send(name, f, $0.baseAddress) } }
        case .dictionary:
            var whole = false
            let items: [[Any]] = v.dictionaryValue.map { k, n in
                if let s = k.base as? String { return [s, n] }
                whole = true
                return [(k.base as? NSNumber) ?? NSNumber(value: 0), n]
            }
            try json(name, Int(MOC_ML_DICT), ["key": whole ? "int64" : "string", "items": items] as [String: Any])
        case .sequence:                                                          // thành mảng Lua
            guard let q = v.sequenceValue else { return }
            let list: [Any] = q.type == .string ? q.stringValues : q.int64Values
            try json(name, Int(MOC_ML_DICT), ["key": "int64", "items": list.enumerated().map { [$0.offset + 1, $0.element] as [Any] }] as [String: Any])
        default: throw ModelFailure("đầu ra \"\(name)\": kiểu không hỗ trợ")
        }
    }
}

@_cdecl("moc_host_ml_predict")
func moc_host_ml_predict(_ id: Int64, _ cpuOnly: Int32, _ items: Int32, _ counts: UnsafePointer<Int32>?, _ lists: UnsafePointer<UnsafePointer<MocFeature>?>?, _ sink: UnsafeMutableRawPointer?, _ err: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?) -> Int32 {
    guard let held = ModelStore.get(id), let counts, let lists, let sink else { err?.pointee = strdup("mô hình đã đóng"); return 1 }
    return autoreleasepool {
        do {
            let m = cpuOnly != 0 ? try held.onCPU() : held
            if let vision = m.vision {
                guard counts[0] == 1, let f = lists[0]?.pointee, let image = cgImage(f) else { throw ModelFailure("cần một ảnh") }
                let found = try m.attempt { try observe(image, $0.vision ?? vision, m.crop) }
                try recognise(image, found, Emitter(sink: sink, item: 0))
                return 0
            }
            let expected = m.model.modelDescription.inputDescriptionsByName
            let inputs: [MLFeatureProvider] = try (0..<Int(items)).map { i in
                var made: [String: MLFeatureValue] = [:]
                for k in 0..<Int(counts[i]) {
                    guard let f = lists[i]?[k] else { continue }
                    let name = String(cString: f.name)
                    made[name] = try value(f, name, expected[name])
                }
                return try MLDictionaryFeatureProvider(dictionary: made)
            }
            let results: [MLFeatureProvider]
            if inputs.count == 1 { results = [try m.attempt { try $0.model.prediction(from: inputs[0], options: MLPredictionOptions()) }] }
            else {
                let batch = try m.attempt { try $0.model.predictions(from: MLArrayBatchProvider(array: inputs), options: MLPredictionOptions()) }
                results = (0..<batch.count).map { batch.features(at: $0) }
            }
            for (i, r) in results.enumerated() {
                let out = Emitter(sink: sink, item: Int32(i))
                for name in r.featureNames.sorted() { if let v = r.featureValue(for: name) { try out.value(name, v) } }
            }
            return 0
        } catch { report(error, err); return 1 }
    }
}

private func observe(_ image: CGImage, _ model: VNCoreMLModel, _ crop: VNImageCropAndScaleOption) throws -> [Any] {
    let request = VNCoreMLRequest(model: model)
    request.imageCropAndScaleOption = crop
    try VNImageRequestHandler(cgImage: image, options: [:]).perform([request])
    return request.results ?? []
}
/// Khung của Vision: chuẩn hoá 0…1, gốc dưới trái. Trả về điểm ảnh của ảnh vào, gốc trên trái.
private func recognise(_ image: CGImage, _ found: [Any], _ out: Emitter) throws {
    let w = Double(image.width), h = Double(image.height)
    var records: [[String: Any]] = [], others = false
    for r in found {
        if let o = r as? VNRecognizedObjectObservation {
            let b = o.boundingBox
            func cut(_ v: Double) -> Int { Int(max(-1e9, min(1e9, v.isFinite ? v : 0))) }                  // whole pixels, the rest is cut off; the confidence is that of the best class, as measured on the original
            records.append(["x": cut(Double(b.minX) * w), "y": cut((1 - Double(b.maxY)) * h), "w": cut(Double(b.width) * w), "h": cut(Double(b.height) * h), "confidence": Double(o.labels.first?.confidence ?? o.confidence) * 100, "name": o.labels.first?.identifier ?? ""])
        } else if let c = r as? VNClassificationObservation { records.append(["confidence": Double(c.confidence) * 100, "name": c.identifier]) }
        else if let f = r as? VNCoreMLFeatureValueObservation { others = true; try out.value(f.featureName, f.featureValue) }
        else if let p = r as? VNPixelBufferObservation { others = true; try out.image(p.featureName ?? "image", p.pixelBuffer) }
    }
    if !records.isEmpty || !others { try out.json("", Int(MOC_ML_RECORDS), records) }
}

/// Các đoạn khớp biểu thức chính quy (cho coreml.new_regex_tokenizer): JSON mảng chuỗi. Dừng được khi biểu thức quá chậm.
@_cdecl("moc_host_regex")
func moc_host_regex(_ pattern: UnsafePointer<CChar>?, _ text: UnsafePointer<CChar>?, _ json: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>?, _ err: UnsafeMutablePointer<CChar>?, _ cap: Int) -> Int32 {
    guard let pattern, let text else { return 1 }
    return autoreleasepool {
        do {
            let s = String(cString: text) as NSString
            var found: [String] = [], stopped = false
            try NSRegularExpression(pattern: String(cString: pattern)).enumerateMatches(in: s as String, options: .reportProgress, range: NSRange(location: 0, length: s.length)) { m, _, stop in
                if moc_host_should_stop() != 0 { stopped = true; stop.pointee = true; return }
                if let m, m.range.length > 0 { found.append(s.substring(with: m.range)) }
            }
            if stopped { throw ModelFailure("Đã dừng") }
            json?.pointee = strdup(String(decoding: try JSONSerialization.data(withJSONObject: found), as: UTF8.self))
            return 0
        } catch { if let err, cap > 0 { strlcpy(err, error.localizedDescription, cap) }; return 1 }
    }
}
#endif
