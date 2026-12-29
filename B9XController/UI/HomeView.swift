import SwiftUI

/// 首页（对照原版 HomeView / ConnectedView）：
/// 顶部设备图 + 连接阶段 + 主参数大字 + 模式卡 + 快捷控制三卡片 + 可自选参数格。
/// 连接阶段直接读 `controller.phase.displayName`（Core 已接好）。
struct HomeView: View {
    @EnvironmentObject private var controller: CoolerController
    @ObservedObject private var appearance = AppearanceSettings.shared
    @Binding var tab: ContentView.Tab
    @State private var showConnectSheet = false
    @State private var showMetricPicker = false
    #if DEBUG
    /// 巡游第 15 步自动打开设备功能页（看 Lumen 步进器 / 滑块截图）。
    @StateObject private var tour = TourDriver.shared
    @State private var showFeaturesTour = false
    #endif

    private var state: CoolerState { controller.state }
    private var connected: Bool { controller.isConnected }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    topRow
                    noticeBanners
                    // Lumen 版式：一张设备主卡（环形读数 + 风扇 + 数值方块）始终在顶部；
                    // 未连接时主卡里显示连接按钮，读数一律 "--"（不编造）。
                    heroCard
                    if connected {
                        metricsCard
                    }

                    LumenSectionHeader("散热模式") {
                        NavigationLink {
                            DeviceFeaturesView()
                        } label: {
                            HStack(spacing: 3) {
                                Text("更多")
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                            }
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Color.b9xAccentLight)
                        }
                        .buttonStyle(.lumenPress)
                    }

                    ModeGridView()

                    OverclockExperienceRow {
                        tab = .automation
                    }

                    quickControls

                    #if DEBUG
                    NavigationLink(destination: DeviceFeaturesView(), isActive: $showFeaturesTour) {
                        EmptyView()
                    }
                    #endif
                }
                .padding(.horizontal, 22)
                .padding(.top, 8)
            }
            .contentMargins(.bottom, 24, for: .scrollContent)
            .topScrollEdgeEffect()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showConnectSheet) {
                NavigationStack {
                    ConnectView()
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("完成") { showConnectSheet = false }
                            }
                        }
                }
            }
            .sheet(isPresented: $showMetricPicker) {
                MetricPickerView()
            }
            #if DEBUG
            .onChange(of: tour.step) { _, step in
                if tour.isTouring && step == 15 { showFeaturesTour = true }
            }
            .onAppear {
                if tour.isTouring && tour.step == 15 { showFeaturesTour = true }
            }
            #endif
        }
    }

    // ------------------------------------------------------------ 连接阶段
    // 直接读控制器发布的 ConnectionPhase（READY 只由首帧 0x13 置位）。

    private var phaseText: String {
        if controller.demoMode { return "演示中" }
        return controller.phase.displayName
    }

    private var phaseColor: Color {
        if controller.demoMode { return .b9xAccentLight }
        switch controller.phase {
        case .ready: return .green
        case .connecting, .scanning, .discovering, .subscribing, .recovering: return .yellow
        case .failed: return .red
        case .flashing: return .b9xAccentLight
        case .idle, .disconnected: return .gray
        }
    }

    private var topRow: some View {
        HStack {
            NavigationLink {
                ConnectView()
            } label: {
                HStack(spacing: 4) {
                    Text("B9X")
                        .font(.system(size: 28, weight: .bold))
                        .tracking(-0.5)
                        .foregroundStyle(.primary)
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(Color.b9xTextDim)
                }
            }
            .buttonStyle(.lumenPress)
            LumenStatusChip(text: phaseText, color: phaseColor)
            Spacer()
            Text("连接")
                .font(.subheadline)
                .foregroundStyle(.primary)
            Toggle("", isOn: Binding(
                get: { connected },
                set: { on in
                    if on {
                        if controller.demoMode { return }
                        if controller.ble.hasLastDevice() {
                            controller.ble.autoConnectLastDevice()
                        } else {
                            showConnectSheet = true
                        }
                    } else {
                        if controller.demoMode {
                            controller.exitDemo()
                        } else {
                            controller.disconnect()
                        }
                    }
                }
            ))
            .labelsHidden()
        }
    }

    /// 首页横幅：假连 / 遗留超频提示（核心层 connectionNote）与最近一次错误。
    @ViewBuilder
    private var noticeBanners: some View {
        if let note = state.connectionNote, !note.isEmpty {
            GlassCard {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.yellow)
                    Text(note)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        if let error = state.lastError, !error.isEmpty {
            GlassCard {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.red)
                    Text(error)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func connectTapped() {
        if controller.demoMode { return }
        if controller.ble.hasLastDevice() {
            controller.ble.autoConnectLastDevice()
        } else {
            showConnectSheet = true
        }
    }

    // ------------------------------------------------------------ 设备主卡（Lumen：环形读数 + 风扇 + 数值方块）

    /// 环形进度：主参数是百分比类（制冷 / 风扇输出）时用它本身；
    /// 否则用制冷输出（设备上报的 coldPercent）。未连接时不画进度。
    private var ringProgress: Double? {
        guard connected else { return nil }
        switch appearance.primaryMetric {
        case .fanOutput: return Double(state.windPercent) / 100
        default: return Double(state.coldPercent) / 100
        }
    }

    private var ringCaption: String {
        appearance.primaryMetric.title
    }

    /// 主卡下方三格数值方块：取显示列表里前三项（去掉已在环里和右侧显示的两项）。
    private var tileMetrics: [HomeMetric] {
        Array(gridMetrics.prefix(3))
    }

    private var heroCard: some View {
        LumenPanel(padding: 20) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 8) {
                    Text(state.deviceName)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Spacer()
                    LumenStatusChip(text: phaseText, color: phaseColor)
                }

                HStack(alignment: .center, spacing: 22) {
                    let primaryValue = connected ? Self.valueString(for: appearance.primaryMetric, state: state, controller: controller) : "--"
                    LumenRing(progress: ringProgress, value: primaryValue, caption: ringCaption, diameter: 140, lineWidth: 11)
                    VStack(alignment: .leading, spacing: 10) {
                        // 风扇图内部按 120pt 画，缩放到 64pt，避免压到左边的环。
                        CoolerImageView()
                            .frame(width: 120, height: 120)
                            .scaleEffect(64.0 / 120.0)
                            .frame(width: 64, height: 64)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(appearance.secondaryMetric.title)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Color.b9xTextDim)
                            let secondaryValue = connected ? Self.valueString(for: appearance.secondaryMetric, state: state, controller: controller) : "--"
                            Text(secondaryValue)
                                .font(.system(size: 22, weight: .bold))
                                .monospacedDigit()
                                .lumenNumeric(secondaryValue)
                                .foregroundStyle(.primary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                if connected {
                    if !tileMetrics.isEmpty {
                        HStack(spacing: 10) {
                            ForEach(tileMetrics) { metric in
                                LumenMetricTile(
                                    title: metric.displayTitle,
                                    value: Self.valueString(for: metric, state: state, controller: controller)
                                )
                            }
                        }
                    }
                } else {
                    // 未连接：主卡里直接给连接按钮（逻辑同顶部“连接”开关）。
                    Button(action: connectTapped) {
                        HStack(spacing: 10) {
                            Image(systemName: "antenna.radiowaves.left.and.right")
                                .font(.system(size: 16, weight: .regular))
                            Text("点此连接 B9X")
                                .font(.system(size: 16, weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .glassBackground(.prominent, in: Capsule())
                    }
                    .buttonStyle(.lumenPress)
                    Text("连接后显示冷板温度、转速和运行参数")
                        .font(.system(size: 13))
                        .foregroundStyle(Color.b9xTextDim)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            }
        }
    }

    // ------------------------------------------------------------ 参数清单

    /// 显示列表里的参数（主参数与辅助参数已在上方主卡出现，这里不再重复）。
    private var gridMetrics: [HomeMetric] {
        appearance.visibleMetrics.filter { $0 != appearance.primaryMetric && $0 != appearance.secondaryMetric }
    }

    /// 方块里放了前三项，清单里放其余项。
    private var listMetrics: [HomeMetric] {
        Array(gridMetrics.dropFirst(3))
    }

    private var metricsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            LumenSectionHeader("参数") {
                Button("自选参数") { showMetricPicker = true }
                    .buttonStyle(.lumenPill)
                    .controlSize(.small)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Color.b9xAccentLight)
            }
            LumenPanel(padding: 20) {
                VStack(alignment: .leading, spacing: 14) {
                    // 稿里 “Uploading photos 71%” 进度行：制冷输出 / 风扇输出（设备上报百分比）。
                    LumenProgressRow(title: HomeMetric.coolingOutput.title, value: "\(state.coldPercent)%", fraction: Double(state.coldPercent) / 100)
                    LumenProgressRow(title: HomeMetric.fanOutput.title, value: "\(state.windPercent)%", fraction: Double(state.windPercent) / 100)
                    let rows = listMetrics.filter { $0 != .coolingOutput && $0 != .fanOutput }
                    if !rows.isEmpty {
                        Rectangle().fill(Lumen.hairline).frame(height: 1)
                        VStack(spacing: 4) {
                            ForEach(rows) { metric in
                                LumenValueRow(
                                    title: metric.displayTitle,
                                    value: Self.valueString(for: metric, state: state, controller: controller)
                                )
                            }
                        }
                    }
                    if appearance.visibleMetrics.contains(where: { $0.isUnavailable }) {
                        Text("功率、供电读数：设备未上报，暂显示 —。")
                            .font(.caption)
                            .foregroundStyle(Color.b9xTextDim)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
        }
    }

    private func dataCell(_ title: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(Color.b9xTextDim)
            Text(value)
                .font(.headline)
                .lumenNumeric(value)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }

    // ------------------------------------------------------------ 快捷控制

    /// Lumen 控制中心：一张卡里三个圆钮（开启时蓝色实心），点进对应页面。
    private var quickControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            LumenSectionHeader("快捷控制")
            LumenPanel(padding: 20) {
                HStack(alignment: .top, spacing: 8) {
                    NavigationLink {
                        LEDView()
                    } label: {
                        LumenControlTile(
                            symbol: "lightbulb",
                            title: "灯光",
                            subtitle: connected
                                ? (state.lightOn ? (B9XProtocol.ledTypes[state.ledType] ?? "开启") : "关闭")
                                : "--",
                            active: connected && state.lightOn
                        )
                    }
                    NavigationLink {
                        ProtectionView()
                    } label: {
                        LumenControlTile(
                            symbol: "shield",
                            title: "保护机制",
                            subtitle: connected ? protectionSubtitle : "--",
                            active: connected && (state.coldProtectionEnabled || state.hotProtectionEnabled)
                        )
                    }
                    NavigationLink {
                        TimerView()
                    } label: {
                        LumenControlTile(
                            symbol: "timer",
                            title: "定时关机",
                            subtitle: connected
                                ? (state.timedShutdownRunning ? "剩余 \(remainingMinutes) 分钟" : "未开启")
                                : "--",
                            active: connected && state.timedShutdownRunning
                        )
                    }
                }
                .buttonStyle(.lumenPress)
            }
        }
    }

    /// 双保护：低温保护已开 + 高温保护位；单保护：只开一个；都不开：已关闭。
    private var protectionSubtitle: String {
        let cold = state.coldProtectionEnabled
        let hot = state.hotProtectionEnabled
        if cold && hot { return "双保护正常" }
        if cold || hot { return "单保护" }
        return "已关闭"
    }

    /// 剩余分钟：设备倒计时以秒存，分钟制倒计时直接取分钟数。
    private var remainingMinutes: Int {
        if state.timedCountdownInMinute {
            return state.timeCountdown
        }
        return (state.timeCountdown + 59) / 60
    }

    // ------------------------------------------------------------ 参数取值

    /// 13 项参数的显示值。功率与供电读数设备未上报，返回 "—"（不编造）。
    static func valueString(for metric: HomeMetric, state: CoolerState, controller: CoolerController) -> String {
        switch metric {
        case .coldPlate:
            let v = state.temperatureValue
            if v.truncatingRemainder(dividingBy: 1) == 0 {
                return String(format: "%.0f°C", v)
            }
            return String(format: "%.1f°C", v)
        case .hotSurface:
            return "\(state.hotSurfaceTemperature)°C"
        case .rpm:
            return "\(state.speed) RPM"
        case .power:
            return "—"
        case .coolingOutput:
            return "\(state.coldPercent)%"
        case .fanOutput:
            return "\(state.windPercent)%"
        case .level:
            return "冷\(state.coldRunLevel) · 风\(state.windRunLevel)"
        case .mode:
            return state.displayModeName
        case .targetTemp:
            return "\(state.targetTemperature)°C"
        case .battery:
            return controller.batteryLevel >= 0 ? "\(controller.batteryLevel)%" : "—"
        case .remaining:
            guard state.timedShutdownRunning else { return "—" }
            let minutes = state.timedCountdownInMinute
                ? state.timeCountdown
                : (state.timeCountdown + 59) / 60
            return "\(minutes) 分钟"
        case .supply:
            return "—"
        case .targetControl:
            switch state.softwareThermalMode {
            case B9XProtocol.thermalModeBattery:
                return "电池 \(state.batteryTargetC)°C"
            case B9XProtocol.thermalModeCoolerTarget:
                return "冷面 \(state.coolerTargetC)°C"
            default:
                return "—"
            }
        }
    }
}

private extension HomeMetric {
    /// “手机电量”格明确标注是电量不是温度；其余项直接用标题。
    var displayTitle: String {
        switch self {
        case .battery: return "手机电量"
        default: return title
        }
    }
}

// ------------------------------------------------------------ 参数自选页

/// 主参数 + 辅助参数 + 显示列表（13 项任选），存在 AppearanceSettings 里。
struct MetricPickerView: View {
    @ObservedObject private var appearance = AppearanceSettings.shared
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("主参数（首页大字）") {
                    ForEach(HomeMetric.allCases) { metric in
                        metricRow(metric, selected: appearance.primaryMetric == metric) {
                            appearance.primaryMetric = metric
                        }
                    }
                }
                Section("辅助参数（主参数下方小字）") {
                    ForEach(HomeMetric.allCases) { metric in
                        metricRow(metric, selected: appearance.secondaryMetric == metric) {
                            appearance.secondaryMetric = metric
                        }
                    }
                }
                Section("显示列表（下方参数格，至少留一项）") {
                    ForEach(HomeMetric.allCases) { metric in
                        Toggle(isOn: Binding(
                            get: { appearance.isMetricVisible(metric) },
                            set: { appearance.setMetricVisible(metric, $0) }
                        )) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(metric.title)
                                if let note = metric.unavailableNote {
                                    Text(note)
                                        .font(.caption)
                                        .foregroundStyle(Color.b9xTextDim)
                                }
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.b9xBackground)
            .navigationTitle("自选参数")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }

    private func metricRow(_ metric: HomeMetric, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(metric.title)
                        .foregroundStyle(.primary)
                    if let note = metric.unavailableNote {
                        Text(note)
                            .font(.caption)
                            .foregroundStyle(Color.b9xTextDim)
                    }
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.b9xAccentLight)
                }
            }
        }
    }
}
