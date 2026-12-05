import Foundation
import Vision
import UIKit

/// Apple Vision으로 글자를 읽고, iOS 기본 형태소 분석으로 단어와 읽는 법을 나눕니다.
/// 모두 휴대폰 안에서 처리되므로 비용이 들지 않습니다.
enum OCR {
    static func recognize(_ image: UIImage) async throws -> [OCRLine] {
        guard let cg = image.cgImage else { return [] }
        return try await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["ja-JP", "en-US"]
            request.usesLanguageCorrection = true
            let handler = VNImageRequestHandler(cgImage: cg, options: [:])
            try handler.perform([request])
            let observations = request.results ?? []
            return observations.compactMap { makeLine($0) }
        }.value
    }

    /// Vision 좌표(왼쪽 아래 기준)를 화면 좌표(왼쪽 위 기준)로
    private static func flip(_ r: CGRect) -> CGRect {
        CGRect(x: r.minX, y: 1 - r.maxY, width: r.width, height: r.height)
    }

    private static func makeLine(_ obs: VNRecognizedTextObservation) -> OCRLine? {
        guard let cand = obs.topCandidates(1).first else { return nil }
        let text = cand.string
        guard text.hasJapanese else { return nil }

        var words: [OCRWord] = []
        for (range, surface) in tokenize(text) where isContentWord(surface) {
            var rect = flip(obs.boundingBox)
            if let box = try? cand.boundingBox(for: range) {
                rect = flip(box.boundingBox)
            }
            words.append(OCRWord(surface: surface, reading: reading(of: surface), rect: rect))
        }
        return OCRLine(text: text, rect: flip(obs.boundingBox), words: words)
    }

    /// 일본어 단어 단위로 나누기
    static func tokenize(_ s: String) -> [(Range<String.Index>, String)] {
        let cf = s as CFString
        let tokenizer = CFStringTokenizerCreate(nil, cf,
                                                CFRange(location: 0, length: CFStringGetLength(cf)),
                                                kCFStringTokenizerUnitWord,
                                                Locale(identifier: "ja") as CFLocale)
        var out: [(Range<String.Index>, String)] = []
        while !CFStringTokenizerAdvanceToNextToken(tokenizer).isEmpty {
            let r = CFStringTokenizerGetCurrentTokenRange(tokenizer)
            if let range = Range(NSRange(location: r.location, length: r.length), in: s) {
                out.append((range, String(s[range])))
            }
        }
        return out
    }

    /// 조사·어미처럼 혼자 눌러 볼 필요가 없는 말은 뺍니다
    private static let skip: Set<String> = [
        "は", "が", "を", "に", "で", "と", "の", "も", "へ", "や", "か", "ね", "よ", "な", "て", "た", "だ",
        "し", "ば", "ん", "う", "ず", "ぬ", "れ", "る", "せ", "さ", "お", "ご",
        "です", "ます", "でし", "まし", "ませ", "から", "まで", "より", "など", "ない", "たい",
        "れる", "られる", "せる", "させる", "よう", "こと", "もの", "って", "けど", "けれど", "でも",
    ]

    private static func isContentWord(_ s: String) -> Bool {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        guard t.hasJapanese, !skip.contains(t) else { return false }
        return true
    }

    /// 히라가나 읽기 (가타카나 단어도 히라가나로)
    static func reading(of s: String) -> String {
        if !s.hasKanji {
            let h = katakanaToHiragana(s)
            return h == s ? "" : h
        }
        let cf = s as CFString
        let tokenizer = CFStringTokenizerCreate(nil, cf,
                                                CFRange(location: 0, length: CFStringGetLength(cf)),
                                                kCFStringTokenizerUnitWord,
                                                Locale(identifier: "ja") as CFLocale)
        var latin = ""
        while !CFStringTokenizerAdvanceToNextToken(tokenizer).isEmpty {
            if let t = CFStringTokenizerCopyCurrentTokenAttribute(tokenizer, kCFStringTokenizerAttributeLatinTranscription) as? String {
                latin += t
            }
        }
        let m = NSMutableString(string: latin)
        _ = CFStringTransform(m as CFMutableString, nil, kCFStringTransformLatinHiragana, false)
        return m as String
    }

    static func katakanaToHiragana(_ s: String) -> String {
        String(String.UnicodeScalarView(s.unicodeScalars.map { u in
            (0x30A1...0x30F6).contains(u.value) ? (Unicode.Scalar(u.value - 0x60) ?? u) : u
        }))
    }
}

extension UIImage {
    /// 회전 정보가 있는 사진을 똑바로 세운 사진으로
    func upright() -> UIImage {
        if imageOrientation == .up { return self }
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: size))
        }
    }
}
