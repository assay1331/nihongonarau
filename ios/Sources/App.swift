import SwiftUI

@main
struct NihongonarauApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.light)
        }
    }
}

/// 한 장의 스크린샷을 보는 동안의 상태
struct Session: Identifiable {
    let id = UUID()
    let image: UIImage
    var lines: [OCRLine]?      // 기록에서 열면 이미 있음, 새 사진이면 nil
    var historyID: UUID?
}

struct RootView: View {
    @StateObject private var store = HistoryStore()
    @State private var session: Session?

    var body: some View {
        ZStack {
            HomeView(store: store) { s in session = s }

            // 사진 화면이 올라올 때 첫 화면을 어둡게
            if session != nil {
                Color.black.opacity(0.32)
                    .ignoresSafeArea()
                    .transition(.opacity)
                    .zIndex(1)
            }

            if let s = session {
                ViewerView(session: s, store: store) { session = nil }
                    .transition(.move(edge: .bottom))
                    .zIndex(2)
            }
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.92), value: session?.id)
    }
}
