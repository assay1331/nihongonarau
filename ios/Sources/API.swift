import Foundation

/// Cloudflare Worker를 거쳐 Claude에게 단어 설명을 받아 옵니다.
/// API 키는 Worker에만 있고, 앱에는 들어 있지 않습니다.
enum API {
    static let endpoint = URL(string: "https://nihongonarau.joseungwan613.workers.dev")!
    /// Worker가 이 앱의 요청인지 구분하는 값 (비밀 키가 아님)
    static let appKey = "nhnr-app-7f3c9a21"

    struct Failure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    static func ask(_ prompt: String) async throws -> String {
        var req = URLRequest(url: endpoint)
        req.httpMethod = "POST"
        req.timeoutInterval = 60
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.setValue(appKey, forHTTPHeaderField: "x-app-key")
        let body: [String: Any] = [
            "max_tokens": 2000,
            "messages": [["role": "user", "content": [["type": "text", "text": prompt]]]],
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: req)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        guard status == 200 else {
            let err = (obj?["error"] as? [String: Any])?["message"] as? String
                ?? String(data: data, encoding: .utf8) ?? ""
            if err.localizedCaseInsensitiveContains("credit balance") {
                throw Failure(message: "AI 크레딧이 부족합니다")
            }
            throw Failure(message: "서버 오류 (\(status))")
        }
        let content = obj?["content"] as? [[String: Any]] ?? []
        return content.compactMap { $0["text"] as? String }.joined()
    }

    static func detail(for ref: WordRef) async throws -> WordDetail {
        let text = try await ask(prompt(for: ref))
        guard let s = text.firstIndex(of: "{"), let e = text.lastIndex(of: "}"), s < e else {
            throw Failure(message: "결과를 읽을 수 없습니다")
        }
        return try JSONDecoder().decode(WordDetail.self, from: Data(text[s...e].utf8))
    }

    static func prompt(for ref: WordRef) -> String {
        let context = ref.context ?? ref.t
        return """
        You help a Korean learner of Japanese. The learner tapped "\(ref.t)" in this sentence from a screenshot: "\(context)".
        Return ONLY JSON, no other text:
        {"t":"dictionary form","r":"hiragana reading of t","m":"short Korean meaning in this context","pos":"Korean part of speech","lv":"N3","kanji":[{"c":"分","lv":"N5","hun":"나눌 분","on":"ぶん, ふん","kun":"わ(ける), わ(かれる)","rad":"刀 (칼 도)","words":["気分","自分","部分"]}],"ex":{"ja":"sentence","ko":"Korean translation","words":[{"t":"半分","r":"はんぶん","m":"절반","pos":"명사","lv":"N4"}]}}
        Rules:
        - t: dictionary form (e.g. 遊び -> 遊ぶ). r: hiragana reading of t, also for katakana words (アイロン -> あいろん).
        - pos: Korean part of speech (명사, 동사, い형용사, な형용사, 부사, 명사·부사 ...).
        - lv: JLPT level N5..N1. For words not in JLPT lists (loanwords etc.) give the closest estimate. Never "".
        - kanji: one entry per distinct kanji in t, in order; [] if none. hun: Korean hanja hun-eum. on: on'yomi in hiragana, comma separated. kun: kun'yomi in hiragana with okurigana in parentheses, comma separated, "" if none. rad: radical with Korean name and sound. words: 6-10 common words using that kanji.
        - ex: if the sentence contains more than just this word, ex.ja must be exactly that sentence; otherwise write one short, easy (N5-N4) sentence that uses the word. ex.ko: natural Korean translation. ex.words: all content words of ex.ja in dictionary form, in order, including this word; no particles or auxiliaries; each with r, m, pos, lv as above.
        - Be accurate.
        """
    }
}

/// 한 번 받아 온 단어 설명은 다시 부르지 않도록 기억
@MainActor
final class DetailCache {
    static let shared = DetailCache()
    private var store: [String: WordDetail] = [:]
    subscript(key: String) -> WordDetail? {
        get { store[key] }
        set { store[key] = newValue }
    }
}
