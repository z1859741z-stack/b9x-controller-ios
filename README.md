# 引擎核心 Plus for iOS

飞智 B6X / B7X / B8X / B9X 散热器第三方控制器，iOS 原生版（Swift / SwiftUI），v0.8.143（227）。

原版是安卓 App（包名 `com.b9x.controller`，v0.8.143，Kotlin + Compose + Miuix），
本仓库是基于 BLE 协议的原生重写，不是源码移植（原版不开源）。
协议参考开源项目 [feizhi-b9x-cooler-client](https://github.com/ShaoCI-Hz/feizhi-b9x-cooler-client)，
服务 `FFE0`、写特征 `FFE1`、通知特征 `FFE4`。

## 功能

- 扫描、连接 B9X 系列散热器（按广播名过滤），断线自动重连
- 散热模式：智能变频 / 固定功率 / 自由变频 / 电池温控 / 目标温控 / 超频模式
- 智能变频二档（静音 / 极寒）、固定功率三档（节能 / 强劲 / 极强）
- 目标温度 -20...16°C、制冷强度 0...175、风量 4000...5700 RPM（步进 100）
- 超频体验（Freeze）：风量最高 5700 RPM，切换其他模式自动退出
- 自定义温度曲线（9 段，温度点 -12...12°C，档位 1...8，仅 B9X）
- 灯效：10 种 B9X 可用效果、颜色 1...8 个、速度慢/中/快三档、亮度 0...100%
- 定时关机（分钟制）、低温保护
- 场景联动：充电随动、游戏联动（快捷指令）、电池智能稳温、手动接管窗口
- 设置导入导出（JSON）、运行日志、诊断
- 宣传演示模式：模拟真实设备状态，不扫描、不连接、不发蓝牙指令
- 快捷指令：App Intents（“设置散热器模式”），可在“快捷指令”里建自动化
- 外观跟随系统（浅色 / 深色自动切换）
- 界面风格：Lumen「Glass controls」——浅色白卡 + 柔和投影、蓝色渐变主按钮、滑动高亮分段控件、Lumen 开关 / 滑块 / 步进器 / 进度条；按下缩放、选中高亮滑动、数字滚动（遵循 D3motion 动效规则，系统“减弱动态效果”或 App 内关闭“界面动画”时不做位移动画）；底栏仍是原生 iOS 26 液态玻璃 Tab 栏；深色有对应变体

## 移植说明

### 照搬

- BLE 协议：命令帧、状态帧解析与开源 Flutter 项目逐行对照
- 核心控制链路：扫描过滤、连接、FFE4 通知、FFE1 写、回调驱动写队列 + 同类合并
- 超频确认、自定义曲线、定时关机、灯效分包、保护开关、设置导入导出
- 界面结构：设备 / 联动 / 更多三 tab，对照原版截图

### iOS 替代实现

| 原版功能 | iOS 做法 |
| --- | --- |
| 游戏检测自动联动（读前台 App） | 快捷指令自动化 + App Intents；App 内无法直接检测 |
| 电池温度追踪 | 用系统热状态（nominal / fair / serious / critical）代替 |
| CPU / GPU 温度读取 | 用系统热状态代替 |
| 快捷磁贴 | 控制中心控件 / 小组件（后续版本）；当前先用快捷指令 |
| 通知栏 | 断连本地通知（需授权） |
| 原生实时动态 | Live Activity（后续版本，需小组件扩展） |
| 连接后恢复上次模式 | 打开 App 自动重连上次设备并恢复模式 |

### 做不到（iOS 系统限制）

- 游戏联动自动触发：iOS 不允许读取其他 App 状态，只能由快捷指令自动化触发
- Shizuku：iOS 没有
- 悬浮窗：iOS 不允许系统级悬浮窗
- 无障碍保活：iOS 没有；用蓝牙后台模式 + 断线自动重连代替
- HyperOS 超级岛：iOS 无对等功能

## 构建

GitHub Actions（macOS runner）自动编译未签名 IPA：

1. 推送到 `main` 即触发 `.github/workflows/ios.yml`
2. 在 Actions 页下载 `B9XController-unsigned-ipa`
3. 用自己的签名工具（全能签等）签名后安装

本地构建需要 Mac + Xcode 26（iOS 26 SDK，Liquid Glass）：

```sh
xcodebuild -project B9XController.xcodeproj -scheme B9XController \
  -sdk iphoneos -configuration Release \
  CODE_SIGNING_ALLOWED=NO
```

## 状态

- 编译：见 Actions（绿灯为通过）
- 蓝牙实机连接：v1 已在真机上验证通过（已连接、冷面 -10.1°C、转速 5700 RPM）；v2 未实测，需实机验证
