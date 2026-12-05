import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

enum Ink {
    static let k = Color(hex: 0x1D1D1F)      // 기본 글자
    static let m = Color(hex: 0x8E8E93)      // 보조 글자
    static let line = Color(hex: 0xECECEC)   // 구분선
    static let sec = Color(hex: 0xF9F9F7)    // 옅은 회색 구역
    static let tag = Color(hex: 0xF0F0F0)
    static let soft = Color(hex: 0xF2F2F2)   // 원형 버튼
    static let blue = Color(hex: 0x3B82F6)
    static let red = Color(hex: 0xD23B3B)
    static let link = Color(hex: 0x2F6FD0)
    static let select = Color(hex: 0x1E78FF, opacity: 0.32)
}

/// JLPT 급수 배지 (N5 노랑, N4 주황, N3 빨강, N2 남색, N1 파랑)
struct LevelBadge: View {
    let lv: String?
    var small = false

    private var colors: (bg: Color, border: Color, fg: Color)? {
        switch normalizedLevel(lv) {
        case "N5": return (Color(hex: 0xFDF6E4), Color(hex: 0xF3E0AD), Color(hex: 0xD58A26))
        case "N4": return (Color(hex: 0xFDEEE6), Color(hex: 0xF6C6AD), Color(hex: 0xD8612A))
        case "N3": return (Color(hex: 0xFDEAEA), Color(hex: 0xF3B7B7), Color(hex: 0xD23B3B))
        case "N2": return (Color(hex: 0xEEF0FF), Color(hex: 0xBCC2F6), Color(hex: 0x4B52D8))
        case "N1": return (Color(hex: 0xE9F3FD), Color(hex: 0xACD0F1), Color(hex: 0x2B7FD4))
        default: return nil
        }
    }

    var body: some View {
        if let c = colors, let name = normalizedLevel(lv) {
            Text(name)
                .font(.system(size: small ? 12 : 14, weight: .semibold))
                .foregroundStyle(c.fg)
                .padding(.horizontal, small ? 6 : 8)
                .padding(.vertical, small ? 4 : 6)
                .background(RoundedRectangle(cornerRadius: 7).fill(c.bg))
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(c.border, lineWidth: small ? 1 : 1.5))
        }
    }
}

func normalizedLevel(_ lv: String?) -> String? {
    guard let s = lv?.uppercased().trimmingCharacters(in: .whitespaces),
          ["N1", "N2", "N3", "N4", "N5"].contains(s) else { return nil }
    return s
}

struct Tag: View {
    let text: String
    var small = false
    init(_ text: String, small: Bool = false) { self.text = text; self.small = small }
    var body: some View {
        Text(text)
            .font(.system(size: small ? 12 : 13, weight: .semibold))
            .foregroundStyle(Color(hex: 0x555555))
            .padding(.horizontal, small ? 7 : 9)
            .padding(.vertical, small ? 3 : 4)
            .background(RoundedRectangle(cornerRadius: 6).fill(Ink.tag))
    }
}

/// 회색 원형 아이콘 버튼 (×, 글자 표시 등)
struct CircleButton: View {
    let systemName: String
    var size: CGFloat = 44
    var filled = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundStyle(filled ? Color.white : Ink.k)
                .frame(width: size, height: size)
                .background(Circle().fill(filled ? Ink.k : Ink.soft))
        }
        .buttonStyle(.plain)
    }
}

/// 점선 한 줄
struct DashedLine: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return p
    }
}

/// 첫 화면의 휴대폰 그림 (160 × 220 기준을 배율로 키우고 줄임)
struct PhoneIllustration: View {
    var scale: CGFloat = 1
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 20).fill(Color.white)
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color(hex: 0xE3E3E3), lineWidth: 2))
                .frame(width: 114, height: 206).offset(x: 23, y: 7)
            bar(58, 8, 40, 40, 0xE9E9E9)
            bar(80, 6, 40, 62, 0xEFEFEF)
            bar(64, 6, 40, 76, 0xEFEFEF)
            Rectangle().fill(Color(hex: 0x3B82F6, opacity: 0.18))
                .frame(width: 62, height: 26).offset(x: 36, y: 100)
            Text("日本語").font(.system(size: 15, weight: .bold)).foregroundStyle(Ink.k)
                .frame(width: 62, height: 26).offset(x: 36, y: 100)
            bar(72, 6, 40, 146, 0xEFEFEF)
            bar(50, 6, 40, 160, 0xEFEFEF)
        }
        .frame(width: 160, height: 220, alignment: .topLeading)
        .scaleEffect(scale, anchor: .topLeading)
        .frame(width: 160 * scale, height: 220 * scale, alignment: .topLeading)
    }

    private func bar(_ w: CGFloat, _ h: CGFloat, _ x: CGFloat, _ y: CGFloat, _ c: UInt32) -> some View {
        RoundedRectangle(cornerRadius: h / 2).fill(Color(hex: c)).frame(width: w, height: h).offset(x: x, y: y)
    }
}

/// 앱 스타일 확인 창
struct ConfirmView: View {
    let title: String
    let message: String
    let ok: String
    let onCancel: () -> Void
    let onOK: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.28).ignoresSafeArea().onTapGesture(perform: onCancel)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(.system(size: 18, weight: .bold)).foregroundStyle(Ink.k)
                Text(message).font(.system(size: 14)).foregroundStyle(Ink.m).padding(.top, 6)
                HStack(spacing: 8) {
                    Button(action: onCancel) {
                        Text("취소").frame(maxWidth: .infinity, minHeight: 48)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Ink.soft))
                            .foregroundStyle(Ink.k)
                    }
                    Button(action: onOK) {
                        Text(ok).frame(maxWidth: .infinity, minHeight: 48)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Ink.red))
                            .foregroundStyle(.white)
                    }
                }
                .buttonStyle(.plain)
                .font(.system(size: 16, weight: .semibold))
                .padding(.top, 20)
            }
            .padding(.horizontal, 20).padding(.top, 24).padding(.bottom, 20)
            .frame(width: 320)
            .background(RoundedRectangle(cornerRadius: 20).fill(Color.white))
        }
    }
}
