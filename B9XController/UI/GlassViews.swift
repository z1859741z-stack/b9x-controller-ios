import SwiftUI
import UIKit

// ------------------------------------------------------------ 主题（Lumen • Glass controls）
// 视觉与动效按 Lumen 设计稿 + D3motion 规则重做：
// - 浅色为主：页面 #f8f8f9、正文 #18191d、次要文字 #797e86、强调蓝 #078cff；
// - 卡片：白色 .92 + 1px 白描边 + 两层柔和投影（0 9 22 / 0 2 5），圆角 21；
// - 主按钮：#26aaff→#0089f9 竖向渐变 + 蓝色投影 + 顶部内高光；未选中格子是 #ececef 灰；
// - 分段控件：灰底 + 一块白色高亮在选项间滑动（.42s cubic-bezier(.22,.8,.2,1)）；
// - 按下缩放 .94（大卡片按宽度换算，压缩 3–6pt），开关/滑块/进度条照稿；
// - 深色给一套对应的深色变体（不是简单反色），系统“减弱动态效果”或 App 内
//   关闭“界面动画”时一律不做位移动画。
// 只改外观与动效：文案、页面结构、BLE 协议与控制逻辑都不动。

private extension UIColor {
    convenience init(lumenHex hex: Int, alpha: CGFloat = 1) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

/// Lumen 设计令牌：颜色（浅 / 深两套）与动效曲线。
enum Lumen {
    static func dynamic(_ light: Int, _ dark: Int, lightAlpha: CGFloat = 1, darkAlpha: CGFloat = 1) -> Color {
        Color(UIColor { trait in
            trait.userInterfaceStyle == .dark
                ? UIColor(lumenHex: dark, alpha: darkAlpha)
                : UIColor(lumenHex: light, alpha: lightAlpha)
        })
    }

    // 颜色
    static let background = dynamic(0xF8F8F9, 0x0E0F12)
    static let ink = dynamic(0x18191D, 0xF2F3F5)
    static let muted = dynamic(0x797E86, 0x9BA0A8)
    static let card = dynamic(0xFFFFFF, 0x1B1C21)
    static let cardBorder = dynamic(0xFFFFFF, 0xFFFFFF, lightAlpha: 1, darkAlpha: 0.07)
    static let chip = dynamic(0xECECEF, 0x2A2B31)
    static let hairline = dynamic(0x18191D, 0xFFFFFF, lightAlpha: 0.08, darkAlpha: 0.10)
    static let track = dynamic(0xEEF0F2, 0x2A2B31)
    static let sliderTrack = dynamic(0xE7E8EB, 0x2E3036)
    static let segmentHighlight = dynamic(0xFFFFFF, 0x3A3B42)
    static let thumb = dynamic(0xFFFFFF, 0xF4F5F7, lightAlpha: 0.95, darkAlpha: 1)
    static let thumbBorder = dynamic(0xFFFFFF, 0xFFFFFF, lightAlpha: 0.93, darkAlpha: 0.6)
    static let soft = dynamic(0xE2F2FF, 0x10304D)
    static let softInk = dynamic(0x067AD9, 0x5CB8FF)
    static let blue = Color(hex: 0x078CFF)
    static let blueTop = Color(hex: 0x26AAFF)
    static let blueBottom = Color(hex: 0x0089F9)
    static let blueShadow = Color(hex: 0x008CFF, opacity: 0.26)
    static let green = Color(hex: 0x23CC65)
    static let switchOff = dynamic(0xDDDDDD, 0x3A3B42)
    static let danger = dynamic(0xD53157, 0xFF6B86)
    static let dangerSoft = dynamic(0xFDE7EC, 0x3B1A23)
    static let shadowWide = dynamic(0x222630, 0x000000, lightAlpha: 0.047, darkAlpha: 0.35)
    static let shadowTight = dynamic(0x202331, 0x000000, lightAlpha: 0.043, darkAlpha: 0.25)
    static let thumbShadow = dynamic(0x172133, 0x000000, lightAlpha: 0.22, darkAlpha: 0.45)

    // 动效（D3motion：按下 90–150ms、标签替换 240–280ms、面板/选中滑块 350–550ms）
    /// 自信落定：选中高亮滑动、面板切换。
    static let settle = Animation.timingCurve(0.22, 0.8, 0.2, 1, duration: 0.42)
    /// 开关拨杆。
    static let toggle = Animation.timingCurve(0.22, 0.8, 0.2, 1, duration: 0.32)
    /// 进度条推进。
    static let progress = Animation.timingCurve(0.22, 0.8, 0.2, 1, duration: 0.55)
    /// 按下压缩。
    static let press = Animation.timingCurve(0.4, 0, 0.2, 1, duration: 0.12)
    /// 局部替换：数字 / 标签滚动、颜色。
    static let local = Animation.timingCurve(0.4, 0, 0.2, 1, duration: 0.26)

    /// 动效开关：系统“减弱动态效果”或 App 内关掉“界面动画”时返回 nil（直接到位）。
    static func motion(_ animation: Animation, reduce: Bool) -> Animation? {
        if reduce || !AppearanceSettings.shared.animationsEnabled { return nil }
        return animation
    }
}

extension Color {
    init(hex: Int, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    /// 页面背景：浅色 #f8f8f9，深色 #0e0f12。
    static let b9xBackground = Lumen.background
    /// 卡片底色：浅色白，深色 #1b1c21（透明度由外观页“卡片透明度”决定）。
    static let b9xCard = Lumen.card
    /// 卡片内未选中格子 / 按钮：浅色 #ececef，深色 #2a2b31。
    static let b9xCard2 = Lumen.chip
    /// 强调蓝 #078cff（填充、滑块、进度条）。
    static let b9xAccent = Lumen.blue
    /// 强调文字蓝：浅色 #067ad9（Lumen 选中态文字），深色 #5cb8ff，两边都看得清。
    static let b9xAccentLight = Lumen.softInk
    /// 次要文字：浅色 #797e86，深色 #9ba0a8。
    static let b9xTextDim = Lumen.muted
    /// 原生 iOS 26 TabView 的选中着色：改用 Lumen 强调蓝 #078cff。
    static let tabSelectionBlue = Lumen.blue
}

/// 液态玻璃是否可用：最低部署目标就是 iOS 26，本机上恒为 true；
/// 保留这个判断是为了在外观页里按原版文案显示降级提示分支。
enum GlassSupport {
    static var isLiquidGlassAvailable: Bool {
        if #available(iOS 26.0, *) { return true }
        return false
    }
}

/// 顶部滚动边缘柔化：内容滚到状态栏下方时淡出，不直接压在状态栏文字上。
/// iOS 26 用系统 scrollEdgeEffectStyle；低版本回退顶部渐变遮罩
///（部署目标若降到 26 以下时生效；当前部署目标就是 26，回退分支平时走不到）。
extension View {
    func topScrollEdgeEffect() -> some View {
        Group {
            if #available(iOS 26, *) {
                self.scrollEdgeEffectStyle(.soft, for: .top)
            } else {
                self.overlay(alignment: .top) {
                    LinearGradient(
                        colors: [Color(.systemBackground), Color(.systemBackground).opacity(0)],
                        startPoint: .top, endPoint: .bottom
                    )
                    .frame(height: 56)
                    .allowsHitTesting(false)
                }
            }
        }
    }
}

// ------------------------------------------------------------ 表面（卡片 / 格子 / 按钮背板）

/// 表面语气：替代原来“随便传一个颜色给玻璃着色”的做法，
/// 每种语气对应 Lumen 稿里的一种表面。
enum LumenTone {
    /// 卡片里的未选中格子 / 次要按钮：#ececef 灰（透明度跟“按钮透明度”滑杆）。
    case neutral
    /// 独立卡片（不在别的卡片里）：白卡 + 描边 + 柔和投影，材质跟外观设置。
    case card
    /// 主按钮 / 选中态：蓝色渐变 + 蓝色投影 + 顶部内高光，白字。
    case prominent
    /// 次要强调（“编辑 / 调整”这类蓝字按钮）：浅蓝 #e2f2ff，蓝字。
    case soft
    /// 危险操作的浅红底。
    case danger
}

/// 卡片表面。材质跟外观设置走：
/// - 液态玻璃：底层真 .glassEffect，上面一层白色（透明度 = 卡片透明度），
///   相当于 Lumen 稿里的 “Glass tint”：透明度调低，玻璃折射就透出来；
/// - 磨砂模糊：系统 ultraThinMaterial + 一层更淡的白；
/// - 普通：纯色白卡。
/// 三种都带 1px 白描边与两层柔和投影。玻璃只放在背景层、不包 GlassEffectContainer
///（容器会把玻璃合成到文字上方糊掉文字，模拟器实测）。
struct LumenCardSurface<S: Shape>: View {
    @ObservedObject private var appearance = AppearanceSettings.shared
    let shape: S

    var body: some View {
        let material = appearance.effectiveMaterial
        let opacity: Double = {
            switch material {
            case .glass: return appearance.cardOpacity
            case .frosted: return appearance.cardOpacity * 0.55
            case .plain: return appearance.cardOpacity
            }
        }()
        ZStack {
            switch material {
            case .glass:
                shape
                    .fill(Color.clear)
                    .glassEffect(.regular, in: shape)
            case .frosted:
                shape.fill(.ultraThinMaterial)
            case .plain:
                EmptyView()
            }
            shape
                .fill(Lumen.card.opacity(opacity))
                .shadow(color: Lumen.shadowWide, radius: 11, x: 0, y: 9)
                .shadow(color: Lumen.shadowTight, radius: 2.5, x: 0, y: 2)
            shape
                .stroke(Lumen.cardBorder, lineWidth: 1)
        }
    }
}

/// 按语气画出的表面（只画，不接点按）。
struct LumenSurface<S: Shape>: View {
    @ObservedObject private var appearance = AppearanceSettings.shared
    let tone: LumenTone
    let shape: S

    var body: some View {
        switch tone {
        case .neutral:
            shape.fill(Lumen.chip.opacity(appearance.buttonOpacity))
        case .card:
            LumenCardSurface(shape: shape)
        case .prominent:
            shape
                .fill(
                    LinearGradient(
                        colors: [Lumen.blueTop, Lumen.blueBottom],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: Lumen.blueShadow, radius: 6.5, x: 0, y: 5)
                .overlay(
                    // 顶部内高光（稿里 inset 0 1px 3px #ffffffa6）+ 25% 白描边。
                    shape.stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.65), Color.white.opacity(0.18)],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        lineWidth: 1
                    )
                )
        case .soft:
            shape.fill(Lumen.soft)
        case .danger:
            shape.fill(Lumen.dangerSoft)
        }
    }
}

/// 圆角卡片（对照原版卡片样式）：Lumen 白卡，圆角 21，内边距 16。
/// 表面放 .background（关掉它自己的点按），整块形状做点按区，
/// 这样 NavigationLink 包卡片时空白处也能点进去。
struct GlassCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(16)
            .background {
                LumenCardSurface(shape: RoundedRectangle(cornerRadius: 21, style: .continuous))
                    .allowsHitTesting(false)
            }
            .contentShape(RoundedRectangle(cornerRadius: 21, style: .continuous))
    }
}

/// 格子 / 按钮 / 胶囊的背板（见 LumenTone）。
/// - 表面放背景层并关掉它自己的点按，按钮在表面上方，点按直接落到按钮上；
/// - contentShape 把整块形状都变成点按区（不然空白处会点穿）。
struct GlassSurfaceModifier<S: Shape>: ViewModifier {
    let tone: LumenTone
    let shape: S

    func body(content: Content) -> some View {
        content
            .background {
                LumenSurface(tone: tone, shape: shape)
                    .allowsHitTesting(false)
            }
            .contentShape(shape)
    }
}

/// 任意颜色的实色背板（兼容旧调用：传颜色进来就是纯色填充）。
struct SolidSurfaceModifier<S: Shape>: ViewModifier {
    let color: Color
    let shape: S

    func body(content: Content) -> some View {
        content
            .background {
                shape
                    .fill(color)
                    .allowsHitTesting(false)
            }
            .contentShape(shape)
    }
}

// ------------------------------------------------------------ 按钮样式

/// 按下压缩（稿里 :active scale .94）：小按钮缩到 .94，宽卡片按宽度换算只压 3–6pt，
/// 不至于整张卡片明显缩一圈。120ms 局部压缩，松手原路回弹，无回弹过冲。
/// 减弱动态效果时改成按下变淡。不改文字颜色（等同 .plain）。
struct LumenPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        LumenPressBody(configuration: configuration)
    }
}

private struct LumenPressBody: View {
    let configuration: ButtonStyleConfiguration
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var width: CGFloat = 0

    var body: some View {
        let pressed = configuration.isPressed
        let motionOn = Lumen.motion(Lumen.press, reduce: reduceMotion) != nil
        let target: CGFloat = width > 0 ? max(0.94, 1 - 8 / width) : 0.94
        configuration.label
            .opacity(isEnabled ? ((pressed && !motionOn) ? 0.6 : 1) : 0.45)
            .scaleEffect(pressed && motionOn ? target : 1)
            .animation(motionOn ? Lumen.press : nil, value: pressed)
            .onGeometryChange(for: CGFloat.self, of: { $0.size.width }) { newWidth in
                width = newWidth
            }
    }
}

/// 白色胶囊按钮（稿里 .pill）：替代原来的 .buttonStyle(.glass)。
/// 文字颜色沿用外面设置的 foregroundStyle；destructive 角色用危险红。
struct LumenPillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        LumenPillBody(configuration: configuration)
    }
}

private struct LumenPillBody: View {
    let configuration: ButtonStyleConfiguration
    @Environment(\.controlSize) private var controlSize
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let small = controlSize == .small || controlSize == .mini
        let pressed = configuration.isPressed
        let motionOn = Lumen.motion(Lumen.press, reduce: reduceMotion) != nil
        labelView
            .lineLimit(1)
            .padding(.horizontal, small ? 12 : 16)
            .padding(.vertical, small ? 7 : 11)
            .background {
                Capsule()
                    .fill(Lumen.card.opacity(0.92))
                    .shadow(color: Lumen.shadowWide, radius: 8, x: 0, y: 5)
                    .shadow(color: Lumen.shadowTight, radius: 2.5, x: 0, y: 2)
                    .overlay(Capsule().stroke(Lumen.cardBorder, lineWidth: 1))
                    .allowsHitTesting(false)
            }
            .contentShape(Capsule())
            .opacity(isEnabled ? ((pressed && !motionOn) ? 0.6 : 1) : 0.45)
            .scaleEffect(pressed && motionOn ? 0.94 : 1)
            .animation(motionOn ? Lumen.press : nil, value: pressed)
    }

    @ViewBuilder
    private var labelView: some View {
        if configuration.role == .destructive {
            configuration.label.foregroundStyle(Lumen.danger)
        } else {
            configuration.label
        }
    }
}

extension ButtonStyle where Self == LumenPressStyle {
    /// 按下压缩，文字颜色不变（替代 .plain）。
    static var lumenPress: LumenPressStyle { LumenPressStyle() }
}

extension ButtonStyle where Self == LumenPillButtonStyle {
    /// 白色胶囊按钮（替代 .glass）。
    static var lumenPill: LumenPillButtonStyle { LumenPillButtonStyle() }
}

// ------------------------------------------------------------ 开关

/// 开关（稿里 #sw）：56×28 胶囊，关灰 #ddd、开绿 #23cc65，白色拨块 29×22 滑动 .32s。
/// 整行（标题 + 开关）都是点按区，行高至少 44pt；labelsHidden 时只画开关本身。
struct LumenToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        LumenToggleBody(configuration: configuration)
    }
}

private struct LumenToggleBody: View {
    let configuration: ToggleStyleConfiguration
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.labelsVisibility) private var labelsVisibility

    var body: some View {
        let isOn = configuration.isOn
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 12) {
                if labelsVisibility != .hidden {
                    configuration.label
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                ZStack(alignment: isOn ? .trailing : .leading) {
                    Capsule()
                        .fill(isOn ? Lumen.green : Lumen.switchOff)
                    Capsule()
                        .fill(Color.white)
                        .frame(width: 29, height: 22)
                        .shadow(color: Lumen.shadowWide, radius: 5, x: 0, y: 3)
                        .shadow(color: Lumen.shadowTight, radius: 1.5, x: 0, y: 1)
                        .padding(3)
                }
                .frame(width: 56, height: 28)
                .animation(Lumen.motion(Lumen.toggle, reduce: reduceMotion), value: isOn)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.45)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(isOn ? Text("开") : Text("关"))
    }
}

// ------------------------------------------------------------ 分段控件

/// 分段控件（稿里 .seg）：#ececef 灰底，一块白色高亮在选项间滑动
///（matchedGeometryEffect，.42s cubic-bezier(.22,.8,.2,1)，打断时从当前位置重定向），
/// 选中项文字蓝 #067ad9。点已选中的项不回调（与系统分段控件一致）。
struct LumenSegmented<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let options: [(Value, String)]
    @Namespace private var highlightSpace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(_ title: String = "", selection: Binding<Value>, options: [(Value, String)]) {
        self.title = title
        self._selection = selection
        self.options = options
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.offset) { item in
                segment(value: item.element.0, label: item.element.1)
            }
        }
        .padding(4)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Lumen.chip)
                .allowsHitTesting(false)
        }
        .animation(Lumen.motion(Lumen.settle, reduce: reduceMotion), value: selection)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(title))
    }

    private func segment(value: Value, label: String) -> some View {
        let selected = value == selection
        return Button {
            if value != selection {
                selection = value
            }
        } label: {
            Text(label)
                .font(.system(size: 13, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .foregroundStyle(selected ? Lumen.softInk : Lumen.muted)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, minHeight: 36)
                .background {
                    if selected {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Lumen.segmentHighlight)
                            .shadow(color: Lumen.shadowWide, radius: 6, x: 0, y: 4)
                            .shadow(color: Lumen.shadowTight, radius: 1.5, x: 0, y: 1)
                            .matchedGeometryEffect(id: "lumen.segment.highlight", in: highlightSpace)
                            .allowsHitTesting(false)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.lumenPress)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

// ------------------------------------------------------------ 滑块

/// 滑块（稿里 input[type=range]）：7pt 轨道 #e7e8eb，蓝色填充到当前值，
/// 44×30 白色胶囊拖柄（白描边 + 投影），整体高 44pt。
/// 只从拖柄开始拖（和系统滑块一样，轨道上竖向滑动照常滚动页面），
/// 拖动时拖柄跟手、按步长取值，值变了才写回（不比系统滑块多发指令）；
/// 开始拖 / 松手分别回调 onEditingChanged(true/false)，读屏可上下轻扫调节。
struct LumenSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double?
    let onEditingChanged: (Bool) -> Void

    @State private var editing = false
    @State private var grabOffset: CGFloat = 0
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let thumbWidth: CGFloat = 44
    private let thumbHeight: CGFloat = 30
    private let trackHeight: CGFloat = 7

    init(
        value: Binding<Double>,
        in range: ClosedRange<Double>,
        step: Double? = nil,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }
    ) {
        self._value = value
        self.range = range
        self.step = step
        self.onEditingChanged = onEditingChanged
    }

    private var fraction: CGFloat {
        let span = range.upperBound - range.lowerBound
        guard span > 0 else { return 0 }
        return CGFloat(min(max((value - range.lowerBound) / span, 0), 1))
    }

    var body: some View {
        GeometryReader { geo in
            let usable = max(geo.size.width - thumbWidth, 1)
            let x = usable * fraction
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Lumen.sliderTrack)
                    .frame(height: trackHeight)
                Capsule()
                    .fill(Lumen.blue)
                    .frame(width: max(trackHeight, x + thumbWidth / 2), height: trackHeight)
                Capsule()
                    .fill(Lumen.thumb)
                    .overlay(Capsule().stroke(Lumen.thumbBorder, lineWidth: 1))
                    .shadow(color: Lumen.thumbShadow, radius: 3.5, x: 0, y: 2)
                    .frame(width: thumbWidth, height: thumbHeight)
                    .scaleEffect(editing && !reduceMotion ? 1.06 : 1)
                    .animation(Lumen.motion(Lumen.press, reduce: reduceMotion), value: editing)
                    .frame(width: thumbWidth, height: 44)
                    .contentShape(Rectangle())
                    .gesture(dragGesture(usable: usable, thumbX: x))
                    .offset(x: x)
            }
            .frame(width: geo.size.width, height: 44)
            .coordinateSpace(.named("lumen.slider.track"))
        }
        .frame(height: 44)
        .opacity(isEnabled ? 1 : 0.45)
        .accessibilityElement(children: .ignore)
        .accessibilityValue(Text(accessibilityValueText))
        .accessibilityAdjustableAction { direction in
            let delta = step ?? (range.upperBound - range.lowerBound) / 20
            switch direction {
            case .increment: commit(value + delta)
            case .decrement: commit(value - delta)
            @unknown default: break
            }
        }
    }

    private var accessibilityValueText: String {
        if let step, step >= 1 { return "\(Int(value.rounded()))" }
        return String(format: "%.2f", value)
    }

    private func dragGesture(usable: CGFloat, thumbX: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("lumen.slider.track"))
            .onChanged { drag in
                if !editing {
                    editing = true
                    grabOffset = drag.startLocation.x - (thumbX + thumbWidth / 2)
                    onEditingChanged(true)
                }
                let center = drag.location.x - grabOffset
                let t = Double(min(max((center - thumbWidth / 2) / usable, 0), 1))
                let raw = range.lowerBound + t * (range.upperBound - range.lowerBound)
                let snapped = snap(raw)
                if snapped != value {
                    value = snapped
                }
            }
            .onEnded { _ in
                editing = false
                onEditingChanged(false)
            }
    }

    private func snap(_ raw: Double) -> Double {
        var v = min(max(raw, range.lowerBound), range.upperBound)
        if let step, step > 0 {
            v = range.lowerBound + ((v - range.lowerBound) / step).rounded() * step
            v = min(max(v, range.lowerBound), range.upperBound)
        }
        return v
    }

    private func commit(_ raw: Double) {
        let snapped = snap(raw)
        guard snapped != value else { return }
        onEditingChanged(true)
        value = snapped
        onEditingChanged(false)
    }
}

// ------------------------------------------------------------ 步进器

/// 步进器（稿里 −/数量/+ 胶囊）：左边标题（含数值，数字滚动），右边白色胶囊里两个 44pt 宽按钮。
/// 按下立即加减一步，按住 0.45 秒后连续加减（与系统步进器一致），到边界自动停；
/// 超出范围时夹在边界上。读屏可上下轻扫调节。
struct LumenStepper<V: Strideable>: View {
    let title: String
    @Binding var value: V
    let range: ClosedRange<V>
    let step: V.Stride
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(_ title: String, value: Binding<V>, in range: ClosedRange<V>, step: V.Stride = 1) {
        self.title = title
        self._value = value
        self.range = range
        self.step = step
    }

    var body: some View {
        HStack(spacing: 12) {
            Text(title)
                .monospacedDigit()
                .contentTransition(.numericText())
                .animation(Lumen.motion(Lumen.local, reduce: reduceMotion), value: title)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 0) {
                LumenRepeatButton(systemName: "minus", enabled: isEnabled && value > range.lowerBound) {
                    set(value.advanced(by: -step))
                }
                Rectangle()
                    .fill(Lumen.hairline)
                    .frame(width: 1, height: 18)
                LumenRepeatButton(systemName: "plus", enabled: isEnabled && value < range.upperBound) {
                    set(value.advanced(by: step))
                }
            }
            .padding(2)
            .background {
                Capsule()
                    .fill(Lumen.card.opacity(0.92))
                    .shadow(color: Lumen.shadowWide, radius: 8, x: 0, y: 5)
                    .shadow(color: Lumen.shadowTight, radius: 2.5, x: 0, y: 2)
                    .overlay(Capsule().stroke(Lumen.cardBorder, lineWidth: 1))
                    .allowsHitTesting(false)
            }
        }
        .frame(minHeight: 44)
        .opacity(isEnabled ? 1 : 0.45)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: set(value.advanced(by: step))
            case .decrement: set(value.advanced(by: -step))
            @unknown default: break
            }
        }
    }

    private func set(_ newValue: V) {
        let clamped = min(max(newValue, range.lowerBound), range.upperBound)
        if clamped != value {
            value = clamped
        }
    }
}

/// 步进器里的单个 −/+ 按钮：按下立即触发，按住连发。
private struct LumenRepeatButton: View {
    let systemName: String
    let enabled: Bool
    let action: () -> Void

    @State private var pressed = false
    @State private var repeatTask: Task<Void, Never>?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(enabled ? Lumen.ink : Lumen.muted.opacity(0.5))
            .frame(width: 44, height: 36)
            .contentShape(Rectangle())
            .scaleEffect(pressed && !reduceMotion ? 0.88 : 1)
            .animation(Lumen.motion(Lumen.press, reduce: reduceMotion), value: pressed)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard !pressed else { return }
                        pressed = true
                        guard enabled else { return }
                        action()
                        repeatTask?.cancel()
                        repeatTask = Task { @MainActor in
                            try? await Task.sleep(for: .milliseconds(450))
                            while !Task.isCancelled {
                                action()
                                try? await Task.sleep(for: .milliseconds(110))
                            }
                        }
                    }
                    .onEnded { _ in
                        pressed = false
                        repeatTask?.cancel()
                        repeatTask = nil
                    }
            )
            .onDisappear {
                repeatTask?.cancel()
                repeatTask = nil
            }
            .accessibilityHidden(true)
    }
}

// ------------------------------------------------------------ 进度条

/// 进度条（稿里 progress）：7pt 高，#eef0f2 轨道，填充用当前 tint（默认强调蓝），
/// 推进动画 .55s。不确定进度（转圈）仍用系统样式。
struct LumenProgressStyle: ProgressViewStyle {
    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        if let fraction = configuration.fractionCompleted {
            LumenProgressBar(fraction: fraction)
        } else {
            ProgressView()
                .progressViewStyle(.circular)
        }
    }
}

private struct LumenProgressBar: View {
    let fraction: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let clamped = CGFloat(min(max(fraction, 0), 1))
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Lumen.track)
                Capsule()
                    .fill(.tint)
                    .frame(width: max(clamped > 0 ? 7 : 0, geo.size.width * clamped))
            }
        }
        .frame(height: 7)
        .animation(Lumen.motion(Lumen.progress, reduce: reduceMotion), value: fraction)
        .accessibilityElement(children: .ignore)
        .accessibilityValue(Text("\(Int((min(max(fraction, 0), 1) * 100).rounded()))%"))
    }
}

// ------------------------------------------------------------ 标签滚动

/// 标签替换（D3motion：旧标签上移淡出、新标签从下方进入，只在文字自身范围内裁切，
/// 卡片和按钮不动）。字体颜色由外面设置。
struct LumenRollText: View {
    let text: String
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        ZStack(alignment: .leading) {
            Text(text)
                .id(text)
                .transition(
                    .asymmetric(
                        insertion: .offset(y: 9).combined(with: .opacity),
                        removal: .offset(y: -9).combined(with: .opacity)
                    )
                )
        }
        .clipped()
        .animation(Lumen.motion(Lumen.local, reduce: reduceMotion), value: text)
    }
}

/// 制冷面温度环。
struct TemperatureRing: View {
    var temperature: Double
    var targetTemperature: Int
    var speed: Int

    private var progress: Double {
        min(max((temperature + 20) / 60, 0), 1)
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Lumen.track, lineWidth: 14)
            Circle()
                .trim(from: 0, to: max(progress, 0.02))
                .stroke(
                    LinearGradient(
                        colors: [Lumen.blueTop, Lumen.blue, Lumen.blueBottom],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    style: StrokeStyle(lineWidth: 14, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            VStack(spacing: 2) {
                HStack(alignment: .lastTextBaseline, spacing: 0) {
                    Text(String(format: "%.1f", temperature))
                        .font(.system(size: 52, weight: .bold))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .foregroundStyle(Lumen.ink)
                    Text("°C")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Color.b9xTextDim)
                }
                Text("制冷面温度")
                    .font(.subheadline)
                    .foregroundStyle(Color.b9xTextDim)
                Text("目标 \(targetTemperature)°C · 风扇 \(speed) RPM")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(Color.b9xTextDim)
            }
        }
        .frame(width: 220, height: 220)
    }
}

/// 数值滑杆：连续值，标题行显示“标题 数值 · 百分比”，不显示电压。
/// 拖动中 onChange 实时回调，松手时 onEditingEnded 再回调一次做确认。
struct ValueSlider: View {
    let title: String
    let value: Binding<Double>
    let range: ClosedRange<Double>
    let step: Double
    let display: String
    let onChange: (Double) -> Void
    let onEditingEnded: (Double) -> Void

    @State private var dragging = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                Spacer()
                Text(display)
                    .font(.subheadline)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .foregroundStyle(Color.b9xAccentLight)
            }
            LumenSlider(
                value: value,
                in: range,
                step: step,
                onEditingChanged: { editing in
                    dragging = editing
                    if !editing {
                        onEditingEnded(value.wrappedValue)
                    }
                }
            )
            .onChange(of: value.wrappedValue) { _, newValue in
                if dragging {
                    onChange(newValue)
                }
            }
        }
    }
}

/// 小统计格。
struct StatCell: View {
    let title: String
    let value: String
    let unit: String

    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(Color.b9xTextDim)
            HStack(alignment: .lastTextBaseline, spacing: 2) {
                Text(value)
                    .font(.title3.bold())
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .foregroundStyle(.primary)
                Text(unit)
                    .font(.caption)
                    .foregroundStyle(Color.b9xTextDim)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .glassBackground(in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// 散热器示意图：圆形金属外圈 + 网纹 + 中央 Y 形标志（对照原版截图，
/// 不要只放雪花）。这是产品图示，配色固定，不跟随系统。
struct CoolerImageView: View {
    var body: some View {
        ZStack {
            // 金属外圈。
            Circle()
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0xF2F3F5), Color(hex: 0xC9CDD4), Color(hex: 0x9AA0AB)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            // 内盘。
            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color(hex: 0x4A5262), Color(hex: 0x232833)],
                        center: .center,
                        startRadius: 8,
                        endRadius: 62
                    )
                )
                .padding(7)
            // 网纹：同心圆 + 放射线，裁成圆形。
            ZStack {
                ForEach(0..<12, id: \.self) { i in
                    Rectangle()
                        .fill(Color.white.opacity(0.14))
                        .frame(width: 1)
                        .rotationEffect(.degrees(Double(i) * 15))
                }
                ForEach([18, 30, 42, 54], id: \.self) { r in
                    Circle()
                        .stroke(Color.white.opacity(0.14), lineWidth: 1)
                        .frame(width: CGFloat(r) * 2, height: CGFloat(r) * 2)
                }
            }
            .frame(width: 112, height: 112)
            .clipShape(Circle())
            // Y 形标志。
            YMarkShape()
                .stroke(
                    LinearGradient(
                        colors: [Color(hex: 0x8FB7FF), Color(hex: 0x3D6FE0)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round)
                )
                .frame(width: 44, height: 52)
            // 左上高光。
            Circle()
                .trim(from: 0.55, to: 0.8)
                .stroke(Color.white.opacity(0.55), lineWidth: 3)
                .padding(4)
        }
    }
}

/// Y 形标志路径（归一化 0...1 坐标内绘制）。
struct YMarkShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let topY = rect.minY + rect.height * 0.04
        let midY = rect.minY + rect.height * 0.52
        let bottomY = rect.maxY - rect.height * 0.04
        let leftX = rect.minX + rect.width * 0.06
        let rightX = rect.maxX - rect.width * 0.06
        let midX = rect.midX
        p.move(to: CGPoint(x: leftX, y: topY))
        p.addLine(to: CGPoint(x: midX, y: midY))
        p.addLine(to: CGPoint(x: rightX, y: topY))
        p.move(to: CGPoint(x: midX, y: midY))
        p.addLine(to: CGPoint(x: midX, y: bottomY))
        return p
    }
}

// ------------------------------------------------------------ 表面封装

extension View {
    /// 格子 / 按钮 / 胶囊的背板（见 LumenTone）。默认 .neutral 灰格子。
    /// 用法：`.glassBackground(.prominent, in: RoundedRectangle(cornerRadius: 14))`。
    func glassBackground<S: Shape>(_ tone: LumenTone = .neutral, in shape: S) -> some View {
        modifier(GlassSurfaceModifier(tone: tone, shape: shape))
    }

    /// 兼容旧调用：传任意颜色 = 纯色背板。
    func glassBackground<S: Shape>(_ color: Color, in shape: S) -> some View {
        modifier(SolidSurfaceModifier(color: color, shape: shape))
    }

    /// 通用液态玻璃（iOS 26 .glassEffect(.regular)，带折射与高光），放在背景层。
    /// 只给不含按钮的形状用；包按钮的视图请用 glassBackground。
    func sharedLiquidGlass<S: Shape>(in shape: S, tint: Color? = nil) -> some View {
        self.background {
            shape
                .fill(Color.clear)
                .glassEffect(tint.map { Glass.regular.tint($0) } ?? .regular, in: shape)
                .allowsHitTesting(false)
        }
    }

    /// 按外观设置给任意形状套 Lumen 卡片表面（材质跟外观设置）。
    func appearanceMaterial<S: Shape>(_ shape: S) -> some View {
        self.background {
            LumenCardSurface(shape: shape)
                .allowsHitTesting(false)
        }
    }

    /// 旧入口（兼容）：按开关决定用液态玻璃还是超薄材质。
    @ViewBuilder func conditionalGlass(_ enabled: Bool) -> some View {
        if enabled {
            self.sharedLiquidGlass(in: Capsule())
        } else {
            self.background(.ultraThinMaterial, in: .capsule)
        }
    }

    /// 主数值（转速 / 温度等）：等宽数字 + 数字滚动，值不变时不动；只做显示，不改数值。
    func lumenNumeric<V: Equatable>(_ value: V) -> some View {
        modifier(LumenNumericModifier(value: value))
    }
}

private struct LumenNumericModifier<V: Equatable>: ViewModifier {
    let value: V
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .monospacedDigit()
            .contentTransition(.numericText())
            .animation(Lumen.motion(Lumen.local, reduce: reduceMotion), value: value)
    }
}
