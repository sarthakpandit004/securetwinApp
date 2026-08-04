import SwiftUI

// MARK: - Toast View (mirrors Toast.js)

struct ToastView: View {
    let message: String
    let type: ToastType
    let onDone: () -> Void

    enum ToastType { case success, error, info }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: iconName)
                .foregroundColor(iconColor)
                .font(.system(size: 15, weight: .semibold))
            Text(message)
                .font(.system(size: 14))
                .foregroundColor(Color(hex: "#1c1c1c"))
                .multilineTextAlignment(.leading)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.12), radius: 12, x: 0, y: 4)
        .padding(.horizontal, 20)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { onDone() }
        }
        .transition(.move(edge: .top).combined(with: .opacity))
        .animation(.spring(duration: 0.35), value: message)
    }

    private var iconName: String {
        switch type {
        case .success: return "checkmark.circle.fill"
        case .error: return "exclamationmark.triangle.fill"
        case .info: return "info.circle.fill"
        }
    }

    private var iconColor: Color {
        switch type {
        case .success: return Color(hex: "#059669")
        case .error: return Color(hex: "#dc2626")
        case .info: return Color(hex: "#3b82f6")
        }
    }
}

// MARK: - Toast Overlay Modifier

struct ToastOverlay: ViewModifier {
    @Binding var message: String?
    var type: ToastView.ToastType = .success

    func body(content: Content) -> some View {
        ZStack(alignment: .top) {
            content
            if let msg = message {
                VStack {
                    ToastView(message: msg, type: type) { message = nil }
                        .padding(.top, 60)
                    Spacer()
                }
                .zIndex(999)
            }
        }
    }
}

extension View {
    func toast(message: Binding<String?>, type: ToastView.ToastType = .success) -> some View {
        modifier(ToastOverlay(message: message, type: type))
    }
}
