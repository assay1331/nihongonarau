import SwiftUI

/// 아래에서 올라오는 단어 창. 예문 단어를 누르면 오른쪽에서 새 창이 넘어오고,
/// 오른쪽으로 밀거나 ‹ 를 누르면 돌아갑니다 (iOS 기본 동작).
struct WordSheet: View {
    let root: WordRef
    @Environment(\.dismiss) private var dismiss
    @State private var path: [WordRef] = []

    var body: some View {
        NavigationStack(path: $path) {
            WordDetailView(ref: root, push: { path.append($0) }, close: { dismiss() })
                .navigationDestination(for: WordRef.self) { ref in
                    WordDetailView(ref: ref, push: { path.append($0) }, close: { dismiss() })
                }
        }
        .tint(Ink.k)
    }
}

struct WordDetailView: View {
    let ref: WordRef
    let push: (WordRef) -> Void
    let close: () -> Void

    @State private var detail: WordDetail?
    @State private var failed: String?

    private var word: String { detail?.t ?? ref.t }
    private var reading: String {
        let r = detail?.r ?? ref.r ?? ""
        return r == word ? "" : r
    }
    private var level: String? { normalizedLevel(detail?.lv) ?? normalizedLevel(ref.lv) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                top
                if word.hasKanji {
                    section(detail?.kanji.map { "한자 (\($0.count))" } ?? "한자") { kanjiContent }
                }
                section("예문") { exampleContent }
                section("외부 링크", white: true) { links }
            }
            .foregroundStyle(Ink.k)
        }
        .background(Color.white)
        .navigationTitle(ref.t)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: close) {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Ink.k)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(Ink.soft))
                }
                .accessibilityLabel("닫기")
            }
        }
        .task(id: ref.id) { await load() }
    }

    // MARK: 윗부분

    private var top: some View {
        VStack(alignment: .leading, spacing: 0) {
            LevelBadge(lv: level)
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(word).font(.system(size: 36, weight: .bold))
                if !reading.isEmpty {
                    Text(reading).font(.system(size: 20)).foregroundStyle(Ink.m)
                }
            }
            .padding(.top, 14)
            Text(detail?.m ?? ref.m ?? (failed == nil ? "불러오는 중…" : "불러오지 못했어요"))
                .font(.system(size: 16))
                .foregroundStyle(detail?.m == nil && ref.m == nil ? Ink.m : Ink.k)
                .padding(.top, 4)
            HStack(spacing: 12) {
                Tag("품사")
                Text(detail?.pos ?? ref.pos ?? "—").font(.system(size: 16))
            }
            .padding(.top, 14)
            if let failed {
                Text(failed).font(.system(size: 13)).foregroundStyle(Ink.red).padding(.top, 10)
            }
        }
        .padding(.horizontal, 20).padding(.top, 22).padding(.bottom, 26)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func section<C: View>(_ title: String, white: Bool = false, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.system(size: 14, weight: .medium)).foregroundStyle(Color(hex: 0x333333))
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20).padding(.top, 22).padding(.bottom, 24)
        .background(white ? Color.white : Ink.sec)
        .overlay(alignment: .top) { Rectangle().fill(Ink.line).frame(height: 1) }
    }

    private var loadingText: some View {
        Text(failed == nil ? "불러오는 중…" : "불러오지 못했어요")
            .font(.system(size: 14)).foregroundStyle(Ink.m)
    }

    // MARK: 한자

    @ViewBuilder
    private var kanjiContent: some View {
        if let list = detail?.kanji {
            VStack(spacing: 10) {
                ForEach(list, id: \.self) { KanjiCard(k: $0) }
            }
        } else {
            loadingText
        }
    }

    // MARK: 예문

    @ViewBuilder
    private var exampleContent: some View {
        if let ex = detail?.ex {
            VStack(alignment: .leading, spacing: 0) {
                Text(ex.ja).font(.system(size: 19, weight: .bold)).lineSpacing(4)
                if let ko = ex.ko {
                    Text(ko).font(.system(size: 14)).foregroundStyle(Color(hex: 0x333333)).padding(.top, 4)
                }
                VStack(spacing: 8) {
                    ForEach(Array((ex.words ?? []).enumerated()), id: \.offset) { _, x in
                        let r = filled(x, context: ex.ja)
                        WordCard(ref: r) { push(r) }
                    }
                }
                .padding(.top, 16)
            }
        } else {
            loadingText
        }
    }

    /// 같은 단어면 위에서 본 급수·읽기를 그대로 쓰기 (급수가 서로 다르게 나오지 않도록)
    private func filled(_ x: WordRef, context: String) -> WordRef {
        var r = x
        r.context = context
        if x.t == word {
            if normalizedLevel(r.lv) == nil { r.lv = level }
            if (r.r ?? "").isEmpty { r.r = reading }
        }
        if (r.r ?? "").isEmpty, !x.t.hasKanji {
            let h = OCR.katakanaToHiragana(x.t)
            if h != x.t { r.r = h }
        }
        return r
    }

    // MARK: 외부 링크

    private var links: some View {
        HStack(spacing: 0) {
            linkItem("weblio", "https://www.weblio.jp/content/" + enc(word, path: true))
            linkItem("ChatGPT", "https://chatgpt.com/?q=" + enc(word + " 뜻과 예문을 알려줘", path: false))
            linkItem("네이버 사전", "https://ja.dict.naver.com/#/search?query=" + enc(word, path: false))
        }
    }

    private func enc(_ s: String, path: Bool) -> String {
        s.addingPercentEncoding(withAllowedCharacters: path ? .urlPathAllowed : .urlQueryAllowed) ?? s
    }

    @ViewBuilder
    private func linkItem(_ title: String, _ url: String) -> some View {
        if let u = URL(string: url) {
            Link(destination: u) {
                HStack(spacing: 6) {
                    Text(title)
                    Image(systemName: "arrow.up.right.square").font(.system(size: 14))
                }
                .font(.system(size: 17))
                .foregroundStyle(Ink.link)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: 불러오기

    private func load() async {
        let key = ref.id
        if let d = DetailCache.shared[key] { detail = d; return }
        do {
            let d = try await API.detail(for: ref)
            DetailCache.shared[key] = d
            detail = d
        } catch {
            failed = error.localizedDescription
        }
    }
}

struct WordCard: View {
    let ref: WordRef
    let tap: () -> Void

    var body: some View {
        Button(action: tap) {
            HStack(spacing: 8) {
                LevelBadge(lv: ref.lv, small: true)
                Text(ref.t).font(.system(size: 17, weight: .bold)).lineLimit(1)
                if let r = ref.r, !r.isEmpty, r != ref.t {
                    Text(r).font(.system(size: 13)).foregroundStyle(Ink.m).lineLimit(1)
                }
                Spacer(minLength: 8)
                Text(ref.m ?? "").font(.system(size: 14)).lineLimit(1)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xC7C7CC))
            }
            .padding(.horizontal, 12).padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Ink.line))
            .foregroundStyle(Ink.k)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct KanjiCard: View {
    let k: KanjiInfo

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(k.c).font(.system(size: 40, weight: .bold)).frame(width: 64)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    LevelBadge(lv: k.lv, small: true)
                    Text(k.hun ?? "").font(.system(size: 15))
                }
                .padding(.bottom, 2)
                row("음독", k.on.map { Text($0) })
                row("훈독", k.kun.map { Self.kunText($0) })
                row("부수", k.rad.map { Text($0) })
                if let ws = k.words, !ws.isEmpty {
                    DashedLine()
                        .stroke(Color(hex: 0xE6E6E6), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                        .frame(height: 1.5)
                        .padding(.top, 6)
                    Text(ws.joined(separator: ", "))
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                        .padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 16).padding(.top, 16).padding(.bottom, 14)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Ink.line))
    }

    @ViewBuilder
    private func row(_ label: String, _ value: Text?) -> some View {
        if let value {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Tag(label, small: true)
                value.font(.system(size: 15)).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    /// 훈독의 오쿠리가나(괄호 안)를 연한 색으로: わ(ける) → わ + ける(연하게)
    static func kunText(_ s: String) -> Text {
        var t = Text("")
        let parts = s.components(separatedBy: CharacterSet(charactersIn: ",、"))
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        for (i, p) in parts.enumerated() {
            if i > 0 { t = t + Text(", ") }
            if let o = p.firstIndex(of: "("), let c = p.lastIndex(of: ")"), o < c {
                t = t + Text(String(p[..<o]))
                    + Text(String(p[p.index(after: o)..<c])).foregroundColor(Color(hex: 0xB0B0B5))
            } else {
                t = t + Text(p)
            }
        }
        return t
    }
}
