import SwiftUI

struct ViewerView: View {
    let session: Session
    @ObservedObject var store: HistoryStore
    let close: () -> Void

    @State private var lines: [OCRLine] = []
    @State private var loading = true
    @State private var errorText: String?
    @State private var toast: String?
    @State private var live = true
    @State private var selected: WordRef?
    @State private var selectedRect: CGRect?

    // 사진 확대
    @State private var scale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @GestureState private var pinch: CGFloat = 1
    @GestureState private var drag: CGSize = .zero

    var body: some View {
        GeometryReader { geo in
            let top: CGFloat = 72
            let bottom: CGFloat = 76
            let availW = geo.size.width * 0.88
            let availH = max(100, geo.size.height - top - bottom)
            let ratio = session.image.size.width / max(1, session.image.size.height)
            let w = min(availW, availH * ratio)
            let h = w / ratio

            ZStack {
                Color.white.ignoresSafeArea()

                photo(CGSize(width: w, height: h))
                    .scaleEffect(scale * pinch)
                    .offset(x: offset.width + drag.width, y: offset.height + drag.height)
                    .position(x: geo.size.width / 2, y: top + availH / 2)
                    .gesture(zoomGesture)

                VStack {
                    HStack {
                        CircleButton(systemName: "xmark", action: close)
                            .accessibilityLabel("닫기")
                        Spacer()
                    }
                    Spacer()
                    HStack(alignment: .center) {
                        status
                        Spacer()
                        if !lines.isEmpty {
                            CircleButton(systemName: "text.viewfinder", filled: live) {
                                withAnimation(.easeOut(duration: 0.2)) { live.toggle() }
                            }
                            .accessibilityLabel("글자 표시")
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
        }
        .task { await analyze() }
        .sheet(item: $selected, onDismiss: { selectedRect = nil }) { ref in
            WordSheet(root: ref)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(24)
        }
    }

    // MARK: 사진 + 글자 표시 + 누를 수 있는 단어

    private func photo(_ size: CGSize) -> some View {
        ZStack(alignment: .topLeading) {
            Image(uiImage: session.image)
                .resizable()
                .frame(width: size.width, height: size.height)

            if live && !lines.isEmpty {
                // 글자 부분만 밝게 남기고 나머지를 어둡게
                Color.black.opacity(0.28)
                    .mask {
                        ZStack {
                            Rectangle()
                            ForEach(lines) { line in
                                RoundedRectangle(cornerRadius: 5)
                                    .frame(width: line.rect.width * size.width + 6,
                                           height: line.rect.height * size.height + 4)
                                    .position(x: line.rect.midX * size.width, y: line.rect.midY * size.height)
                                    .blendMode(.destinationOut)
                            }
                        }
                        .compositingGroup()
                    }
                    .allowsHitTesting(false)

                ForEach(lines) { line in
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(Color.white, lineWidth: 1.5)
                        .frame(width: line.rect.width * size.width + 6,
                               height: line.rect.height * size.height + 4)
                        .position(x: line.rect.midX * size.width, y: line.rect.midY * size.height)
                        .allowsHitTesting(false)
                }
            }

            if let r = selectedRect {
                Rectangle()
                    .fill(Ink.select)
                    .frame(width: r.width * size.width + 4, height: r.height * size.height + 2)
                    .position(x: r.midX * size.width, y: r.midY * size.height)
                    .allowsHitTesting(false)
            }

            ForEach(lines) { line in
                ForEach(line.words) { word in
                    Color.clear
                        .contentShape(Rectangle())
                        .frame(width: max(24, word.rect.width * size.width),
                               height: word.rect.height * size.height + 16)
                        .position(x: word.rect.midX * size.width, y: word.rect.midY * size.height)
                        .onTapGesture { select(word, in: line) }
                        .accessibilityLabel(word.surface)
                        .accessibilityAddTraits(.isButton)
                }
            }
        }
        .frame(width: size.width, height: size.height)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Ink.line))
    }

    private var zoomGesture: some Gesture {
        SimultaneousGesture(
            MagnificationGesture()
                .updating($pinch) { value, state, _ in state = value }
                .onEnded { value in
                    let s = min(5, max(1, scale * value))
                    withAnimation(.easeOut(duration: 0.2)) {
                        scale = s < 1.05 ? 1 : s
                        if scale == 1 { offset = .zero }
                    }
                },
            DragGesture(minimumDistance: 10)
                .updating($drag) { value, state, _ in
                    if scale > 1 { state = value.translation }
                }
                .onEnded { value in
                    if scale > 1 {
                        offset.width += value.translation.width
                        offset.height += value.translation.height
                    }
                }
        )
    }

    @ViewBuilder
    private var status: some View {
        if loading {
            HStack(spacing: 8) {
                ProgressView().tint(.white)
                Text("글자 읽는 중…")
            }
            .pill()
        } else if let errorText {
            Text(errorText).pill()
        } else if let toast {
            Text(toast).pill().transition(.opacity)
        }
    }

    // MARK: 동작

    private func select(_ word: OCRWord, in line: OCRLine) {
        selectedRect = word.rect
        selected = WordRef(t: word.surface,
                           r: word.reading.isEmpty ? nil : word.reading,
                           context: line.text)
    }

    private func analyze() async {
        if let saved = session.lines {
            lines = saved
            loading = false
            return
        }
        do {
            let result = try await OCR.recognize(session.image)
            lines = result
            loading = false
            if result.isEmpty {
                errorText = "일본어를 찾지 못했어요"
            } else {
                store.add(image: session.image, lines: result)
                withAnimation { toast = "궁금한 단어를 눌러 보세요" }
                try? await Task.sleep(nanoseconds: 2_600_000_000)
                withAnimation { toast = nil }
            }
        } catch {
            loading = false
            errorText = "글자를 읽지 못했어요"
        }
    }
}

private extension View {
    func pill() -> some View {
        self
            .font(.system(size: 15))
            .foregroundStyle(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 10)
            .background(Capsule().fill(Ink.k))
    }
}
