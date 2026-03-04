import SwiftUI

// MARK: - Star Depth Layer (星星深度层级)
enum StarDepthLayer {
    case far      // 远景 - 小而暗 (50%)
    case mid      // 中景 - 中等大小 (35%)
    case near     // 近景 - 大而亮 (15%)

    var sizeMultiplier: CGFloat {
        switch self {
        case .far: return 0.7
        case .mid: return 1.0
        case .near: return 1.3
        }
    }

    var opacityRange: ClosedRange<Double> {
        switch self {
        case .far: return 0.25...0.45
        case .mid: return 0.40...0.70
        case .near: return 0.65...0.95
        }
    }
}

// MARK: - Star Particle Model (星星粒子)
struct StarParticle: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var size: CGFloat
    var opacity: Double
    var animationDuration: Double
    var animationDelay: Double
    var color: Color  // 星星颜色
    var twinkleIntensity: Double  // 闪烁强度
    var depthLayer: StarDepthLayer  // 深度层级
}

// MARK: - Starry Background View (星空背景)
struct ParticleBackground: View {
    let particleCount: Int

    @State private var particles: [StarParticle] = []
    @State private var animate = false

    // 性能优化: 限制有光晕的大星星数量
    private let maxGlowStars = 8

    init(particleCount: Int = 40) {  // 默认降至 40 个
        self.particleCount = particleCount
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(particles) { particle in
                    // 星星主体
                    Circle()
                        .fill(particle.color)
                        .frame(width: particle.size, height: particle.size)
                        .blur(radius: particle.size > 2 ? 0.5 : 0)
                        .position(
                            x: particle.x * geometry.size.width,
                            y: particle.y * geometry.size.height
                        )
                        .opacity(animate ? particle.opacity : particle.opacity * 0.3)
                        .scaleEffect(animate ? 1 : 0.6)
                        .animation(
                            Animation
                                .easeInOut(duration: particle.animationDuration)
                                .repeatForever(autoreverses: true)
                                .delay(particle.animationDelay),
                            value: animate
                        )
                }

                // 光晕层: 只为最大的几颗星星添加光晕，减少渲染开销
                ForEach(glowParticles) { particle in
                    Circle()
                        .fill(particle.color.opacity(0.3))
                        .frame(width: particle.size * 3, height: particle.size * 3)
                        .blur(radius: 3)
                        .position(
                            x: particle.x * geometry.size.width,
                            y: particle.y * geometry.size.height
                        )
                        .opacity(animate ? particle.twinkleIntensity : 0)
                        .animation(
                            Animation
                                .easeInOut(duration: particle.animationDuration * 0.8)
                                .repeatForever(autoreverses: true)
                                .delay(particle.animationDelay),
                            value: animate
                        )
                }
            }
            .drawingGroup()  // 性能优化: 使用 Metal 渲染
            .onAppear {
                generateStars()
                animate = true
            }
        }
        .allowsHitTesting(false)
    }

    /// 只返回最大的几颗星星用于光晕渲染
    private var glowParticles: [StarParticle] {
        particles
            .filter { $0.size > 2.5 }
            .sorted { $0.size > $1.size }
            .prefix(maxGlowStars)
            .map { $0 }
    }

    private func generateStars() {
        // 星星颜色：冷调钛银色系 (移除纯白，保持与钛金属主题协调)
        let starColors: [Color] = [
            // 主色调 - 冷调钛银 (高权重)
            Color(hex: "E8E9EB"),  // 冰钛银 (最亮星)
            Color(hex: "E8E9EB"),  // 冰钛银 (增加权重)
            Color(hex: "D4D5D7"),  // 亮钛银
            Color(hex: "D4D5D7"),  // 亮钛银 (增加权重)
            Color(hex: "C5C6C8"),  // 柔和钛银 (过渡色)
            Color(hex: "B8B9BB"),  // 钛银光晕
            Color(hex: "B8B9BB"),  // 钛银光晕 (增加权重)
            // 中间调 - 中性钛灰
            Color(hex: "9A9B9D"),  // 中钛灰
            Color(hex: "8E9092"),  // 暗钛银
            // 深色调 - 深钛灰
            Color(hex: "848789"),  // 钛金属灰
            // 暖调点缀 - 微妙陶土调 (极少数，呼应陶土橙按钮)
            Color(hex: "D4C4BA"),  // 微暖钛银
        ]

        particles = (0..<particleCount).map { _ in
            // 深度层级分配: 50% 远景, 35% 中景, 15% 近景
            let depthRoll = Double.random(in: 0...1)
            let depth: StarDepthLayer
            if depthRoll < 0.50 {
                depth = .far
            } else if depthRoll < 0.85 {
                depth = .mid
            } else {
                depth = .near
            }

            // 近景层的星星有更高概率成为亮星
            let isBrightStar = depth == .near && Double.random(in: 0...1) > 0.5

            let baseSize = isBrightStar ?
                CGFloat.random(in: 2.5...4.0) :
                CGFloat.random(in: 1.0...2.5)

            return StarParticle(
                x: CGFloat.random(in: 0...1),
                y: CGFloat.random(in: 0...1),
                size: baseSize * depth.sizeMultiplier,
                opacity: Double.random(in: depth.opacityRange),
                animationDuration: Double.random(in: 2...5),
                animationDelay: Double.random(in: 0...3),
                color: starColors.randomElement() ?? Color(hex: "D4D5D7"),
                twinkleIntensity: isBrightStar ? Double.random(in: 0.35...0.55) : 0.15,
                depthLayer: depth
            )
        }
    }
}

// MARK: - Rising Particle Model (上升粒子)
struct RisingParticle: Identifiable {
    let id = UUID()
    var x: CGFloat           // 水平位置 (0-1)
    var size: CGFloat        // 粒子大小
    var duration: Double     // 上升持续时间
    var delay: Double        // 动画延迟
}

// MARK: - Rising Particles View (上升粒子效果)
struct RisingParticles: View {
    let particleCount: Int
    let color: Color

    @State private var particles: [RisingParticle] = []

    init(particleCount: Int = 20, color: Color = .violetGlow) {
        self.particleCount = particleCount
        self.color = color
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                ForEach(particles) { particle in
                    RisingParticleView(
                        particle: particle,
                        color: color,
                        screenHeight: geometry.size.height
                    )
                    .position(x: particle.x * geometry.size.width, y: geometry.size.height)
                }
            }
            .onAppear {
                generateParticles()
            }
        }
        .allowsHitTesting(false)
    }

    private func generateParticles() {
        particles = (0..<particleCount).map { _ in
            RisingParticle(
                x: CGFloat.random(in: 0.05...0.95),
                size: CGFloat.random(in: 2...4),
                duration: Double.random(in: 5...8),
                delay: Double.random(in: 0...6)
            )
        }
    }
}

// MARK: - Single Rising Particle View
struct RisingParticleView: View {
    let particle: RisingParticle
    let color: Color
    let screenHeight: CGFloat

    @State private var animate = false

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: particle.size, height: particle.size)
            .opacity(animate ? 0 : 0.8)
            .offset(y: animate ? -screenHeight * 1.2 : 0)
            .scaleEffect(animate ? 1 : 0.3)
            .onAppear {
                withAnimation(
                    Animation
                        .easeOut(duration: particle.duration)
                        .repeatForever(autoreverses: false)
                        .delay(particle.delay)
                ) {
                    animate = true
                }
            }
    }
}

// MARK: - Glow Orb View (光晕球体 - 钛金属风格)
struct GlowOrb: View {
    let color: Color
    let size: CGFloat
    let position: UnitPoint
    let animationDuration: Double
    let maxOpacity: Double

    @State private var animate = false
    @State private var breathPhase: CGFloat = 0  // 呼吸相位

    init(
        color: Color = Color(hex: "848789"),  // 钛金属灰
        size: CGFloat = 300,
        position: UnitPoint = .topTrailing,
        animationDuration: Double = 12,
        maxOpacity: Double = 0.20  // 钛金属微妙光晕
    ) {
        self.color = color
        self.size = size
        self.position = position
        self.animationDuration = animationDuration
        self.maxOpacity = maxOpacity
    }

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // 外层微妙晕染 (仅大尺寸光晕)
                if size > 280 {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    color.opacity(maxOpacity * 0.12),
                                    color.opacity(0)
                                ],
                                center: .center,
                                startRadius: size * 0.3,
                                endRadius: size * 0.9
                            )
                        )
                        .frame(width: size * 1.6, height: size * 1.6)
                        .blur(radius: 50)
                        .opacity(animate ? 1 : 0.5)
                }

                // 主光晕 - 添加呼吸节奏
                Circle()
                    .fill(color)
                    .frame(width: size, height: size)
                    .blur(radius: 70 + breathPhase * 12)
                    .opacity(animate ? maxOpacity * (1.0 + Double(breathPhase) * 0.25) : maxOpacity * 0.4)

                // 内核光点（更亮）
                Circle()
                    .fill(color)
                    .frame(width: size * 0.3, height: size * 0.3)
                    .blur(radius: 30 + breathPhase * 6)
                    .opacity(animate ? maxOpacity * 1.4 : maxOpacity * 0.6)
            }
            .position(
                x: positionX(in: geometry),
                y: positionY(in: geometry)
            )
            .offset(
                x: animate ? 25 : -10,
                y: animate ? 20 : -5
            )
            .animation(
                Animation
                    .easeInOut(duration: animationDuration)
                    .repeatForever(autoreverses: true),
                value: animate
            )
            .onAppear {
                animate = true
                // 呼吸动画 (比主动画更快的节奏)
                withAnimation(
                    Animation
                        .easeInOut(duration: animationDuration * 0.55)
                        .repeatForever(autoreverses: true)
                ) {
                    breathPhase = 1.0
                }
            }
        }
        .drawingGroup()  // 性能优化: 使用 Metal 渲染
        .allowsHitTesting(false)
    }

    private func positionX(in geometry: GeometryProxy) -> CGFloat {
        switch position {
        case .topLeading, .leading, .bottomLeading:
            return -size / 4
        case .topTrailing, .trailing, .bottomTrailing:
            return geometry.size.width + size / 4
        default:
            return geometry.size.width / 2
        }
    }

    private func positionY(in geometry: GeometryProxy) -> CGFloat {
        switch position {
        case .topLeading, .top, .topTrailing:
            return -size / 4
        case .bottomLeading, .bottom, .bottomTrailing:
            return geometry.size.height + size / 4
        default:
            return geometry.size.height / 2
        }
    }
}

// MARK: - Background Style
enum BackgroundStyle {
    case starryNight    // 暗夜星空 (默认)
    case classic        // 经典紫色渐变
    case minimal        // 极简纯色
}

// MARK: - Combined Background View (星空背景)
struct AnimatedBackground: View {
    var style: BackgroundStyle = .starryNight
    var enableParticles: Bool = true       // 星星粒子
    var enableRisingParticles: Bool = false // 上升粒子 (星空主题默认关闭)
    var enableGlowOrbs: Bool = true        // 发光球体

    // 支持 Reduce Motion 系统设置
    @Environment(\.accessibilityReduceMotion) var reduceMotion

    var body: some View {
        ZStack {
            switch style {
            case .starryNight:
                // 钛金属纯黑背景
                ThemeGradients.starryBackground

                // 双色光晕 - 钛金属色系 (增强动态范围)
                if enableGlowOrbs && !reduceMotion {
                    GlowOrb(
                        color: Color(hex: "9A9B9D"),  // 中钛灰
                        size: 340,  // 增大 20pt
                        position: .topTrailing,
                        animationDuration: 15,
                        maxOpacity: 0.18  // 提高可见度
                    )

                    GlowOrb(
                        color: Color(hex: "B8B9BB"),  // 亮钛银
                        size: 300,  // 增大 20pt
                        position: .bottomLeading,
                        animationDuration: 18,
                        maxOpacity: 0.14  // 提高可见度
                    )
                }

                // 星星粒子 - 冷调钛银色系 + 深度层次 (优化: 40个以平衡性能)
                if enableParticles && !reduceMotion {
                    ParticleBackground(particleCount: 40)
                }

                // 上升粒子（可选）
                if enableRisingParticles && !reduceMotion {
                    RisingParticles(particleCount: 15, color: Color(hex: "B8B9BB"))
                        .opacity(0.5)
                }

            case .classic:
                // 经典渐变背景
                ThemeGradients.backgroundDark

                if enableGlowOrbs && !reduceMotion {
                    GlowOrb(
                        color: .purpleGlow,
                        size: 280,
                        position: .topTrailing,
                        animationDuration: 12,
                        maxOpacity: 0.20
                    )

                    GlowOrb(
                        color: .pinkGlow,
                        size: 240,
                        position: .bottomLeading,
                        animationDuration: 14,
                        maxOpacity: 0.18
                    )
                }

                if enableParticles && !reduceMotion {
                    ParticleBackground(particleCount: 30)
                        .opacity(0.6)
                }

            case .minimal:
                // 极简纯色背景
                Color.backgroundPrimary
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Starry Night Background (星空背景快捷方式)
struct MinimalBackground: View {
    var showGlow: Bool = true

    var body: some View {
        AnimatedBackground(
            style: .starryNight,
            enableParticles: showGlow,
            enableGlowOrbs: showGlow
        )
    }
}

// MARK: - Starry Background (别名)
typealias StarryBackground = MinimalBackground

#Preview {
    AnimatedBackground()
}
