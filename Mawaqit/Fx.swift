import SwiftUI

// ===================== تأثيرات حركية بأسلوب React Bits =====================
// BlurText و AnimatedList و ShinyText و StarBorder و CountUp (عدّاد يتدحرج)، منقولة إلى SwiftUI.
// كلها تتوقف عند تفعيل «تقليل الحركة» في إعدادات الآيفون.

/// BlurText: يظهر النص من ضباب خفيف مع صعود بسيط
struct BlurIn: ViewModifier {
    var delay: Double = 0
    var key: String = ""
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var shown = false
    func body(content: Self.Content) -> some View {
        content
            .blur(radius: reduce || shown ? 0 : 8)
            .opacity(reduce || shown ? 1 : 0)
            .offset(y: reduce || shown ? 0 : 8)
            .onAppear { animate() }
            .onChange(of: key) { _ in shown = false; animate() }
    }
    private func animate() {
        guard !reduce else { return }
        withAnimation(.easeOut(duration: 0.55).delay(delay)) { shown = true }
    }
}

/// AnimatedList: كل عنصر يدخل بعد الذي قبله
struct StaggerIn: ViewModifier {
    let index: Int
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var shown = false
    func body(content: Self.Content) -> some View {
        content
            .opacity(reduce || shown ? 1 : 0)
            .scaleEffect(reduce || shown ? 1 : 0.92)
            .onAppear {
                guard !reduce else { return }
                withAnimation(.spring(response: 0.45, dampingFraction: 0.8).delay(0.04 * Double(index))) { shown = true }
            }
    }
}

/// ShinyText: لمعة تمر فوق النص كل بضع ثوانٍ
struct Shiny: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var phase: CGFloat = -1
    func body(content: Self.Content) -> some View {
        content.overlay {
            if !reduce {
                GeometryReader { g in
                    LinearGradient(colors: [.clear, .white.opacity(0.75), .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: g.size.width * 0.45)
                        .offset(x: phase * g.size.width * 1.5)
                        .blendMode(.plusLighter)
                }
                .mask(content)
                .allowsHitTesting(false)
                .onAppear {
                    withAnimation(.linear(duration: 2.6).delay(0.8).repeatForever(autoreverses: false)) { phase = 1 }
                }
            }
        }
    }
}

/// StarBorder: ضوء يدور حول حافة البطاقة
struct StarBorder: ViewModifier {
    let radius: CGFloat
    let color: Color
    @Environment(\.accessibilityReduceMotion) private var reduce
    @State private var angle: Double = 0
    func body(content: Self.Content) -> some View {
        content.overlay {
            if !reduce {
                RoundedRectangle(cornerRadius: radius)
                    .strokeBorder(
                        AngularGradient(colors: [.clear, .clear, color.opacity(0.9), .clear, .clear], center: .center, angle: .degrees(angle)),
                        lineWidth: 2)
                    .allowsHitTesting(false)
                    .onAppear { withAnimation(.linear(duration: 5).repeatForever(autoreverses: false)) { angle = 360 } }
            }
        }
    }
}

/// CountUp: الأرقام تتدحرج عند تغيّرها
struct RollingDigits: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduce
    func body(content: Self.Content) -> some View {
        Group { if reduce { content } else { content.contentTransition(.numericText()) } }
    }
}

extension View {
    func blurIn(delay: Double = 0, key: String = "") -> some View { modifier(BlurIn(delay: delay, key: key)) }
    func staggerIn(_ i: Int) -> some View { modifier(StaggerIn(index: i)) }
    func shiny() -> some View { modifier(Shiny()) }
    func starBorder(_ r: CGFloat, _ c: Color) -> some View { modifier(StarBorder(radius: r, color: c)) }
    func rollingDigits() -> some View { modifier(RollingDigits()) }
}
