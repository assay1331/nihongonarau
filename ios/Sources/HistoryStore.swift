import SwiftUI
import UIKit

/// 분석한 사진과 단어 위치를 휴대폰 안에 저장합니다 (최대 30개).
@MainActor
final class HistoryStore: ObservableObject {
    @Published private(set) var items: [HistoryItem] = []
    private var thumbs: [UUID: UIImage] = [:]
    private let dir: URL

    init() {
        dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("history", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        load()
    }

    private var indexURL: URL { dir.appendingPathComponent("index.json") }
    private func imageURL(_ id: UUID) -> URL { dir.appendingPathComponent("\(id.uuidString).jpg") }

    private func load() {
        guard let data = try? Data(contentsOf: indexURL),
              let list = try? JSONDecoder().decode([HistoryItem].self, from: data) else { return }
        items = list
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(items) {
            try? data.write(to: indexURL, options: .atomic)
        }
    }

    @discardableResult
    func add(image: UIImage, lines: [OCRLine]) -> UUID {
        let id = UUID()
        if let data = image.jpegData(compressionQuality: 0.9) {
            try? data.write(to: imageURL(id), options: .atomic)
        }
        items.insert(HistoryItem(id: id, date: Date(), lines: lines), at: 0)
        while items.count > 30 {
            let old = items.removeLast()
            thumbs[old.id] = nil
            try? FileManager.default.removeItem(at: imageURL(old.id))
        }
        persist()
        return id
    }

    func delete(_ id: UUID) {
        items.removeAll { $0.id == id }
        thumbs[id] = nil
        try? FileManager.default.removeItem(at: imageURL(id))
        persist()
    }

    func image(_ id: UUID) -> UIImage? {
        UIImage(contentsOfFile: imageURL(id).path)
    }

    func thumbnail(_ id: UUID) -> UIImage? {
        if let t = thumbs[id] { return t }
        guard let img = image(id), img.size.width > 0 else { return nil }
        let w: CGFloat = 240
        let size = CGSize(width: w, height: img.size.height * w / img.size.width)
        let t = img.preparingThumbnail(of: size) ?? img
        thumbs[id] = t
        return t
    }
}
