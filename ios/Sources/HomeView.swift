import SwiftUI
import PhotosUI

struct HomeView: View {
    @ObservedObject var store: HistoryStore
    let open: (Session) -> Void

    @State private var pick: PhotosPickerItem?
    @State private var pendingDelete: HistoryItem?

    var body: some View {
        ZStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("스크린샷 일본어 읽기")
                            .font(.system(size: 28, weight: .bold))
                        Text("스크린샷을 고르고, 궁금한 단어를 누르세요.")
                            .font(.system(size: 15))
                            .foregroundStyle(Ink.m)
                    }
                    .padding(.top, 20)

                    PhotosPicker(selection: $pick, matching: .images) {
                        pickCard
                    }
                    .buttonStyle(.plain)

                    if !store.items.isEmpty {
                        history
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
                .foregroundStyle(Ink.k)
            }
            .background(Color.white)

            if let item = pendingDelete {
                ConfirmView(title: "기록을 삭제할까요?",
                            message: "삭제한 기록은 되돌릴 수 없어요.",
                            ok: "삭제",
                            onCancel: { withAnimation(.easeOut(duration: 0.2)) { pendingDelete = nil } },
                            onOK: {
                                store.delete(item.id)
                                withAnimation(.easeOut(duration: 0.2)) { pendingDelete = nil }
                            })
                    .transition(.opacity)
            }
        }
        .onChange(of: pick) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self),
                   let img = UIImage(data: data) {
                    open(Session(image: img.upright(), lines: nil, historyID: nil))
                }
                pick = nil
            }
        }
    }

    // 스크린샷 고르기 카드: 기록이 있으면 작게
    @ViewBuilder
    private var pickCard: some View {
        let compact = !store.items.isEmpty
        Group {
            if compact {
                HStack(spacing: 16) {
                    PhoneIllustration(scale: 0.34)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("스크린샷 고르기").font(.system(size: 17, weight: .semibold))
                        Text("고르면 바로 분석을 시작합니다").font(.system(size: 15)).foregroundStyle(Ink.m)
                    }
                    Spacer(minLength: 0)
                }
                .padding(22)
            } else {
                VStack(spacing: 12) {
                    PhoneIllustration(scale: 0.875)
                        .padding(.bottom, 8)
                    Text("스크린샷 고르기").font(.system(size: 17, weight: .semibold))
                    Text("고르면 바로 분석을 시작합니다").font(.system(size: 15)).foregroundStyle(Ink.m)
                }
                .frame(maxWidth: .infinity, minHeight: 440)
            }
        }
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 16).fill(Ink.sec))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Ink.line))
        .contentShape(Rectangle())
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("최근 기록").font(.system(size: 15, weight: .semibold))
                Spacer()
                Text("\(store.items.count)개").font(.system(size: 13)).foregroundStyle(Ink.m)
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                ForEach(store.items) { item in
                    HistoryCard(item: item, thumb: store.thumbnail(item.id)) {
                        if let img = store.image(item.id) {
                            open(Session(image: img, lines: item.lines, historyID: item.id))
                        }
                    } onDelete: {
                        withAnimation(.easeOut(duration: 0.2)) { pendingDelete = item }
                    }
                }
            }
        }
    }
}

private struct HistoryCard: View {
    let item: HistoryItem
    let thumb: UIImage?
    let onOpen: () -> Void
    let onDelete: () -> Void

    private static let fmt: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ko_KR")
        f.dateFormat = "M월 d일 HH:mm"
        return f
    }()

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 0) {
                Ink.sec
                    .aspectRatio(3 / 4, contentMode: .fit)
                    .overlay(alignment: .top) {
                        if let thumb {
                            Image(uiImage: thumb).resizable().scaledToFill()
                        }
                    }
                    .clipped()
                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title).font(.system(size: 13, weight: .semibold)).lineLimit(1)
                    Text(Self.fmt.string(from: item.date) + " · 단어 \(item.wordCount)개")
                        .font(.system(size: 12)).foregroundStyle(Ink.m).lineLimit(2)
                }
                .padding(.horizontal, 10).padding(.top, 8).padding(.bottom, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Ink.line))
        }
        .buttonStyle(.plain)
        .overlay(alignment: .topTrailing) {
            Button(action: onDelete) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Ink.k)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(Color.white.opacity(0.92)))
            }
            .buttonStyle(.plain)
            .padding(6)
            .accessibilityLabel("기록 삭제")
        }
    }
}
