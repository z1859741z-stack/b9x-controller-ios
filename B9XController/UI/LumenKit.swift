import SwiftUI
import UIKit

// ------------------------------------------------------------ Lumen 组合件（第二版：版式重做）
// 第一版只换了颜色；这一版按 Lumen 展示板的“组件构图”重排页面：
// - LumenNavList：竖向导航列表 + 一条浅蓝高亮轨道在行间滑动（稿里 Home / Inbox / Projects）；
// - LumenRing：环形进度 + 中心等宽大数字（稿里 Cloud space 93%）；
// - LumenMetricTile：白色小方块大数字 + 下方小标签（稿里 02 : 14 : 32 倒计时）；
// - LumenControlTile：控制中心圆形按钮（稿里飞行模式 / Wi-Fi 圆钮），开启时蓝色实心；
// - LumenIconBadge：图标圆底徽章（细线图标，Lucide 2.1 线宽观感）；
// - LumenMenuRow：菜单行（稿里 Rename / Duplicate 菜单：图标 + 标题 + 右侧值）；
// - LumenStatusChip：状态胶囊（圆点 + 文字）；
// - LumenSectionHeader：分区标题（小号灰字 + 右侧操作）。
// 只是版式与组件，数值一律由调用方传入真实设备值，不在这里编造。

/// 分区标题：页面上每个分区的标题行。
struct LumenSectionHeader<Trailing: View>: View {
    let title: String
    let trailing: Trailing

    init(_ title: String, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Lumen.muted)
            Spacer()
            trailing
        }
        .padding(.horizontal, 6)
        .padding(.top, 8)
    }
}

extension LumenSectionHeader where Trailing == EmptyView {
    init(_ title: String) {
        self.init(title) { EmptyView() }
    }
}

/// 状态胶囊：圆点 + 文字，白底柔和投影。
struct LumenStatusChip: View {
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text(text)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Lumen.ink)
                .lineLimit(1)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 6)
        .background {
            Capsule()
                .fill(Lumen.chip.opacity(0.8))
                .allowsHitTesting(false)
        }
    }
}

/// 图标徽章：圆底 + 细线图标。active 时蓝色实心白图标（稿里选中的圆钮）。
struct LumenIconBadge: View {
    let symbol: String
    var active: Bool = false
    var size: CGFloat = 36

    init(_ symbol: String, active: Bool = false, size: CGFloat = 36) {
        self.symbol = symbol
        self.active = active
        self.size = size
    }

    /// 细线风格（Lucide）：有空心版就用空心版（"bolt.fill" → "bolt"）。
    private var outlineSymbol: String {
        guard symbol.hasSuffix(".fill") else { return symbol }
        let stripped = String(symbol.dropLast(5))
        return UIImage(systemName: stripped) != nil ? stripped : symbol
    }

    var body: some View {
        Image(systemName: outlineSymbol)
            .font(.system(size: size * 0.42, weight: .regular))
            .symbolVariant(.none)
            .foregroundStyle(active ? Color.white : Lumen.softInk)
            .frame(width: size, height: size)
            .background {
                if active {
                    LumenSurface(tone: .prominent, shape: Circle())
                } else {
                    Circle().fill(Lumen.soft)
                }
            }
    }
}

/// 环形进度 + 中心大数字（稿里 Cloud space 93%）。
/// progress 为 nil 时只画灰轨道（未连接 / 设备没上报）。
struct LumenRing: View {
    let progress: Double?
    let value: String
    let caption: String
    var diameter: CGFloat = 148
    var lineWidth: CGFloat = 12
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(progress: Double?, value: String, caption: String, diameter: CGFloat = 148, lineWidth: CGFloat = 12) {
        self.progress = progress
        self.value = value
        self.caption = caption
        self.diameter = diameter
        self.lineWidth = lineWidth
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(Lumen.track, lineWidth: lineWidth)
            if let progress {
                Circle()
                    .trim(from: 0, to: CGFloat(min(max(progress, 0), 1)))
                    .stroke(
                        LinearGradient(colors: [Lumen.blueTop, Lumen.blueBottom], startPoint: .top, endPoint: .bottom),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .shadow(color: Lumen.blueShadow, radius: 4, x: 0, y: 2)
                    .animation(Lumen.motion(Lumen.progress, reduce: reduceMotion), value: progress)
            }
            VStack(spacing: 2) {
                Text(value)
                    .font(.system(size: diameter * 0.22, weight: .bold))
                    .monospacedDigit()
                    .tracking(-0.5)
                    .lumenNumeric(value)
                    .foregroundStyle(Lumen.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text(caption)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Lumen.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(lineWidth + 8)
        }
        .frame(width: diameter, height: diameter)
    }
}

/// 数值方块（稿里倒计时 02 : 14 : 32）：白色方块里的等宽大数字，标签在方块下方。
struct LumenMetricTile: View {
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 7) {
            Text(value)
                .font(.system(size: 19, weight: .semibold))
                .monospacedDigit()
                .lumenNumeric(value)
                .foregroundStyle(Lumen.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Lumen.card)
                        .shadow(color: Lumen.shadowWide, radius: 9, x: 0, y: 6)
                        .shadow(color: Lumen.shadowTight, radius: 2, x: 0, y: 1)
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Lumen.cardBorder, lineWidth: 1))
                        .allowsHitTesting(false)
                }
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Lumen.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }
}

/// 控制中心圆钮（稿里飞行模式 / Wi-Fi / 热点圆钮）：圆形按钮 + 下方标题与状态。
struct LumenControlTile: View {
    let symbol: String
    let title: String
    let subtitle: String
    let active: Bool

    var body: some View {
        VStack(spacing: 9) {
            LumenIconBadge(symbol, active: active, size: 58)
            VStack(spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Lumen.ink)
                    .lineLimit(1)
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(Lumen.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }
}

/// 菜单行（稿里 Rename / Duplicate / Copy link 菜单）：图标徽章 + 标题（+ 小字说明）+ 右侧值 + 箭头。
struct LumenMenuRow: View {
    let symbol: String
    let title: String
    var subtitle: String? = nil
    var value: String? = nil
    var showsChevron: Bool = true

    var body: some View {
        HStack(spacing: 14) {
            LumenIconBadge(symbol, size: 34)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Lumen.ink)
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(Lumen.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            Spacer(minLength: 8)
            if let value {
                Text(value)
                    .font(.system(size: 14))
                    .monospacedDigit()
                    .foregroundStyle(Lumen.muted)
                    .lineLimit(1)
            }
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(Lumen.muted.opacity(0.7))
            }
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
    }
}

/// 竖向导航列表（稿里 Home / Inbox / Projects / Settings）：
/// 每行图标 + 标题，选中行有一条浅蓝高亮在行间滑动（matchedGeometryEffect，Lumen.settle），
/// 选中行文字与图标变蓝，右侧显示对勾。点按回调由调用方决定发什么指令。
struct LumenNavList<Value: Hashable>: View {
    struct Item: Identifiable {
        let value: Value
        let symbol: String
        let title: String
        var id: String { title }
    }

    let items: [Item]
    let selection: Value
    var identifier: (Value) -> String = { _ in "" }
    let onSelect: (Value) -> Void
    @Namespace private var track
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(items: [Item], selection: Value, identifier: @escaping (Value) -> String = { _ in "" }, onSelect: @escaping (Value) -> Void) {
        self.items = items
        self.selection = selection
        self.identifier = identifier
        self.onSelect = onSelect
    }

    var body: some View {
        VStack(spacing: 2) {
            ForEach(items) { item in
                let selected = item.value == selection
                Button {
                    onSelect(item.value)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 17, weight: .regular))
                            .symbolVariant(.none)
                            .frame(width: 24)
                        Text(item.title)
                            .font(.system(size: 16, weight: selected ? .semibold : .regular))
                        Spacer()
                        if selected {
                            Image(systemName: "checkmark")
                                .font(.system(size: 13, weight: .semibold))
                                .transition(.opacity)
                        }
                    }
                    .foregroundStyle(selected ? Lumen.softInk : Lumen.ink)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 46)
                    .background {
                        if selected {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Lumen.soft)
                                .matchedGeometryEffect(id: "lumen.nav.track", in: track)
                                .allowsHitTesting(false)
                        }
                    }
                    .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.lumenPress)
                .accessibilityIdentifier(identifier(item.value))
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .animation(Lumen.motion(Lumen.settle, reduce: reduceMotion), value: selection)
    }
}

/// 进度行（稿里 Uploading photos 71%）：标题 + 右侧百分比 + 细进度条。
struct LumenProgressRow: View {
    let title: String
    let value: String
    let fraction: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(Lumen.ink)
                Spacer()
                Text(value)
                    .font(.system(size: 13))
                    .monospacedDigit()
                    .lumenNumeric(value)
                    .foregroundStyle(Lumen.muted)
            }
            ProgressView(value: min(max(fraction ?? 0, 0), 1))
                .progressViewStyle(LumenProgressStyle())
        }
    }
}

/// 数据行：左标签右等宽数值（参数清单）。
struct LumenValueRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 15))
                .foregroundStyle(Lumen.muted)
            Spacer()
            Text(value)
                .font(.system(size: 15, weight: .semibold))
                .monospacedDigit()
                .lumenNumeric(value)
                .foregroundStyle(Lumen.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(minHeight: 30)
    }
}

/// Lumen 卡片的统一内边距版本（20pt），给重排后的分区用。
struct LumenPanel<Content: View>: View {
    var padding: CGFloat = 20
    let content: Content

    init(padding: CGFloat = 20, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                LumenCardSurface(shape: RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .allowsHitTesting(false)
            }
            .contentShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}
