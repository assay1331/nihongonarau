import Foundation
import CoreGraphics

/// 사진 속 단어 하나. rect는 사진 크기를 1로 본 비율 좌표(왼쪽 위 기준)
struct OCRWord: Identifiable, Codable, Hashable {
    var id = UUID()
    var surface: String      // 화면에 쓰인 그대로 (예: 遊び)
    var reading: String      // 히라가나 (iOS 기본 기능으로 계산)
    var rect: CGRect
}

/// 사진 속 한 줄
struct OCRLine: Identifiable, Codable, Hashable {
    var id = UUID()
    var text: String
    var rect: CGRect
    var words: [OCRWord]
}

/// 단어 창에 넘기는 단어 정보
struct WordRef: Codable, Hashable, Identifiable {
    var t: String
    var r: String?
    var m: String?
    var pos: String?
    var lv: String?
    var context: String?     // 이 단어가 쓰인 문장

    var id: String { t + "|" + (context ?? "") }
}

struct KanjiInfo: Codable, Hashable {
    var c: String
    var lv: String?
    var hun: String?
    var on: String?
    var kun: String?
    var rad: String?
    var words: [String]?
}

struct Example: Codable, Hashable {
    var ja: String
    var ko: String?
    var words: [WordRef]?
}

/// AI가 알려 주는 단어 상세
struct WordDetail: Codable {
    var t: String?
    var r: String?
    var m: String?
    var pos: String?
    var lv: String?
    var kanji: [KanjiInfo]?
    var ex: Example?
}

struct HistoryItem: Codable, Identifiable, Hashable {
    var id: UUID
    var date: Date
    var lines: [OCRLine]

    var title: String { lines.first(where: { !$0.text.isEmpty })?.text ?? "일본어 없음" }
    var wordCount: Int { lines.reduce(0) { $0 + $1.words.count } }
}

extension String {
    var hasKanji: Bool { range(of: "\\p{Han}", options: .regularExpression) != nil }
    var hasJapanese: Bool { range(of: "[\\p{Han}\\p{Hiragana}\\p{Katakana}]", options: .regularExpression) != nil }
}
