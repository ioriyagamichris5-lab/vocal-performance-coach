import SwiftUI

/// The app's restrained dark-first palette and motion constants.
enum LiquidGlassTheme {
    static let obsidian = Color(hex: 0x07090F)
    static let midnight = Color(hex: 0x0E1320)
    static let cyan = Color(hex: 0x38BDF8)
    static let cyanIce = Color(hex: 0x67E8F9)
    static let mint = Color(hex: 0x34D399)
    static let amber = Color(hex: 0xFBBF24)
    static let coral = Color(hex: 0xFB7185)
    static let textPrimary = Color(hex: 0xF8FAFC)
    static let textSecondary = Color(hex: 0x94A3B8)
    static let textTertiary = Color(hex: 0x64748B)

    static let spring = Animation.spring(response: 0.36, dampingFraction: 0.82)
    static let quickSpring = Animation.spring(response: 0.28, dampingFraction: 0.86)
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

/// A slow, low-contrast light field behind the glass surfaces.
@MainActor
struct AmbientObsidianBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [LiquidGlassTheme.obsidian, LiquidGlassTheme.midnight],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                Canvas { context, size in
                    let time = timeline.date.timeIntervalSinceReferenceDate
                    let phase = CGFloat(time.truncatingRemainder(dividingBy: 18) / 18)

                    drawBloom(
                        in: &context,
                        center: CGPoint(
                            x: size.width * (0.18 + 0.16 * phase),
                            y: size.height * (0.14 + 0.08 * CGFloat(sin(time * 0.16)))
                        ),
                        radius: min(size.width, size.height) * 0.46,
                        color: LiquidGlassTheme.cyan.opacity(0.13)
                    )

                    drawBloom(
                        in: &context,
                        center: CGPoint(
                            x: size.width * (0.84 - 0.12 * phase),
                            y: size.height * (0.76 + 0.06 * CGFloat(cos(time * 0.13)))
                        ),
                        radius: min(size.width, size.height) * 0.40,
                        color: LiquidGlassTheme.mint.opacity(0.075)
                    )
                }
            }
            .allowsHitTesting(false)
        }
        .ignoresSafeArea()
    }

    private func drawBloom(
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        color: Color
    ) {
        let rect = CGRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        )
        context.addFilter(.blur(radius: 58))
        context.fill(
            Path(ellipseIn: rect),
            with: .radialGradient(
                Gradient(colors: [color, color.opacity(0)]),
                center: center,
                startRadius: 0,
                endRadius: radius
            )
        )
    }
}

/// A glass surface that uses the native iOS 26 implementation when compiled with
/// a toolchain that knows about it, and a material fallback on every older SDK.
@MainActor
struct LiquidGlassModifier: ViewModifier {
    let cornerRadius: CGFloat
    let tint: Color
    let interactive: Bool

    init(cornerRadius: CGFloat, tint: Color = .clear, interactive: Bool = false) {
        self.cornerRadius = cornerRadius
        self.tint = tint
        self.interactive = interactive
    }

    @ViewBuilder
    func body(content: Content) -> some View {
#if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content
                .glassEffect(
                    .regular,
                    in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                )
                .overlay(specularStroke(cornerRadius: cornerRadius))
                .overlay(tintOverlay(cornerRadius: cornerRadius))
        } else {
            fallback(content: content)
        }
#else
        fallback(content: content)
#endif
    }

    @ViewBuilder
    private func fallback(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.055),
                                        tint.opacity(tint == .clear ? 0 : 0.08),
                                        Color.white.opacity(0.018)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
            }
            .overlay(specularStroke(cornerRadius: cornerRadius))
            .overlay(tintOverlay(cornerRadius: cornerRadius))
            .shadow(color: Color.black.opacity(0.22), radius: 24, y: 12)
    }

    private func specularStroke(cornerRadius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .stroke(
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.34),
                        Color.white.opacity(0.08),
                        Color.white.opacity(0.015)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: 1
            )
            .allowsHitTesting(false)
    }

    @ViewBuilder
    private func tintOverlay(cornerRadius: CGFloat) -> some View {
        if tint != .clear {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(tint.opacity(interactive ? 0.12 : 0.055))
                .allowsHitTesting(false)
        }
    }
}

/// Groups nearby native glass shapes so iOS 26 can blend them naturally.
@MainActor
struct LiquidGlassContainer<Content: View>: View {
    let spacing: CGFloat
    let content: Content

    init(spacing: CGFloat = 18, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
#if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) {
                content
            }
        } else {
            content
        }
#else
        content
#endif
    }
}

@MainActor
extension View {
    func liquidGlass(
        cornerRadius: CGFloat,
        tint: Color = .clear,
        interactive: Bool = false
    ) -> some View {
        modifier(
            LiquidGlassModifier(
                cornerRadius: cornerRadius,
                tint: tint,
                interactive: interactive
            )
        )
    }

    func liquidGlassCard(tint: Color = .clear) -> some View {
        liquidGlass(cornerRadius: 26, tint: tint)
    }

    func liquidGlassPill(tint: Color = .clear, interactive: Bool = false) -> some View {
        liquidGlass(cornerRadius: 999, tint: tint, interactive: interactive)
    }
}
