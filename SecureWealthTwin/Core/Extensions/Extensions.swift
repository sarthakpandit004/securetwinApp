import SwiftUI
import Foundation

// MARK: - Number Formatting (mirrors fmt() and Intl helpers from JS)

extension Double {
    /// Format as Indian Rupees with compact notation (mirrors JS fmt())
    var inrFormatted: String {
        if self >= 1_00_00_000 {
            return "₹\(String(format: "%.1f", self / 1_00_00_000))Cr"
        } else if self >= 1_00_000 {
            return "₹\(String(format: "%.1f", self / 1_00_000))L"
        } else {
            let formatter = NumberFormatter()
            formatter.numberStyle = .decimal
            formatter.groupingSeparator = ","
            formatter.groupingSize = 3
            formatter.secondaryGroupingSize = 2
            return "₹\(formatter.string(from: NSNumber(value: self)) ?? "\(Int(self))")"
        }
    }

    var inrFull: String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = ","
        formatter.groupingSize = 3
        formatter.secondaryGroupingSize = 2
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 0
        return "₹\(formatter.string(from: NSNumber(value: self)) ?? "\(Int(self))")"
    }

    var percentFormatted: String {
        let sign = self >= 0 ? "+" : ""
        return "\(sign)\(String(format: "%.1f", self))%"
    }
}

extension Int {
    var inrFormatted: String { Double(self).inrFormatted }
    var inrFull: String { Double(self).inrFull }
}

// MARK: - Color extensions

extension Color {
    init(hex: String) {
        var hex = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if hex.hasPrefix("#") { hex.removeFirst() }
        var rgb: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&rgb)
        let r = Double((rgb >> 16) & 0xFF) / 255
        let g = Double((rgb >> 8) & 0xFF) / 255
        let b = Double(rgb & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

// MARK: - View modifiers

struct RoundedCard: ViewModifier {
    var radius: CGFloat = AppRadius.large
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: radius))
            .overlay(
                RoundedRectangle(cornerRadius: radius)
                    .stroke(Color(.separator).opacity(0.5), lineWidth: 0.5)
            )
            .cardShadow()
    }
}

extension View {
    func roundedCard(radius: CGFloat = AppRadius.large, padding: CGFloat = 16) -> some View {
        modifier(RoundedCard(radius: radius, padding: padding))
    }
}

// MARK: - Animated counter

struct AnimatingNumber: View {
    let value: Double
    let format: (Double) -> String
    @State private var displayValue: Double = 0
    var duration: Double = 1.2

    var body: some View {
        Text(format(displayValue))
            .onAppear {
                withAnimation(.easeOut(duration: duration)) {
                    displayValue = value
                }
            }
            .onChange(of: value) { _, new in
                withAnimation(.easeOut(duration: duration)) {
                    displayValue = new
                }
            }
    }
}

// MARK: - Shimmer Loading Effect

struct Shimmer: ViewModifier {
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geo in
                    LinearGradient(
                        stops: [
                            .init(color: .clear, location: 0),
                            .init(color: .white.opacity(0.4), location: 0.5),
                            .init(color: .clear, location: 1)
                        ],
                        startPoint: .init(x: phase, y: 0),
                        endPoint: .init(x: phase + 1, y: 0)
                    )
                    .frame(width: geo.size.width * 3)
                    .offset(x: -geo.size.width + phase * geo.size.width * 3)
                }
            )
            .onAppear {
                withAnimation(.linear(duration: 1.4).repeatForever(autoreverses: false)) {
                    phase = 1
                }
            }
    }
}

extension View {
    func shimmer() -> some View { modifier(Shimmer()) }
}

// MARK: - Haptic feedback

enum Haptic {
    static func light() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    static func medium() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func error() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
    static func warning() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
}
