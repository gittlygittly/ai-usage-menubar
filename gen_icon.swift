// 生成 App 图标: swift gen_icon.swift <输出路径> [variant]
// variant: 1 = 弧形仪表 (默认) · 2 = 层叠额度条 · 3 = 阶梯信号条
import AppKit

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon_1024.png"
let variant = CommandLine.arguments.count > 2 ? Int(CommandLine.arguments[2]) ?? 1 : 1
let S: CGFloat = 1024

// 各方案的配色(深→浅渐变)
let palettes: [Int: [NSColor]] = [
    1: [NSColor(srgbRed: 0.36, green: 0.78, blue: 0.85, alpha: 1),
        NSColor(srgbRed: 0.16, green: 0.52, blue: 0.78, alpha: 1),
        NSColor(srgbRed: 0.09, green: 0.31, blue: 0.60, alpha: 1)],
    2: [NSColor(srgbRed: 0.60, green: 0.55, blue: 0.95, alpha: 1),
        NSColor(srgbRed: 0.42, green: 0.34, blue: 0.85, alpha: 1),
        NSColor(srgbRed: 0.27, green: 0.19, blue: 0.62, alpha: 1)],
    3: [NSColor(srgbRed: 0.42, green: 0.85, blue: 0.60, alpha: 1),
        NSColor(srgbRed: 0.18, green: 0.68, blue: 0.45, alpha: 1),
        NSColor(srgbRed: 0.07, green: 0.44, blue: 0.32, alpha: 1)],
]

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(S), pixelsHigh: Int(S),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

// macOS 圆角方形底 + 渐变
let inset: CGFloat = 100
let square = NSRect(x: inset, y: inset, width: S - 2 * inset, height: S - 2 * inset)
let base = NSBezierPath(roundedRect: square, xRadius: 185, yRadius: 185)
NSGradient(colors: palettes[variant] ?? palettes[1]!)!.draw(in: base, angle: -75)

// 玻璃高光:上半透白
NSGraphicsContext.current?.saveGraphicsState()
base.addClip()
NSGradient(colors: [NSColor(white: 1, alpha: 0.28), NSColor(white: 1, alpha: 0.02)])!
    .draw(in: NSRect(x: inset, y: S / 2, width: S - 2 * inset, height: S / 2 - inset), angle: -90)
NSGraphicsContext.current?.restoreGraphicsState()

// 前景统一的柔和投影
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.22)
shadow.shadowBlurRadius = 22
shadow.shadowOffset = NSSize(width: 0, height: -8)

let c = NSPoint(x: S / 2, y: S / 2)

switch variant {

// 方案 1:弧形仪表 —— 用一段圆环表示"还剩多少",中间一个圆点作指针轴
case 1:
    NSGraphicsContext.current?.saveGraphicsState()
    shadow.set()
    let r = S * 0.235, lw = S * 0.105
    // 轨道(半透明整圈,留底部缺口)
    let track = NSBezierPath()
    track.appendArc(withCenter: c, radius: r, startAngle: 215, endAngle: -35, clockwise: true)
    track.lineWidth = lw
    track.lineCapStyle = .round
    NSColor(white: 1, alpha: 0.32).setStroke()
    track.stroke()
    // 已填充部分(约 72%)
    let fill = NSBezierPath()
    fill.appendArc(withCenter: c, radius: r, startAngle: 215, endAngle: 215 - 250 * 0.72, clockwise: true)
    fill.lineWidth = lw
    fill.lineCapStyle = .round
    NSColor.white.setStroke()
    fill.stroke()
    NSGraphicsContext.current?.restoreGraphicsState()
    // 中心圆点
    NSColor.white.setFill()
    NSBezierPath(ovalIn: NSRect(x: c.x - S * 0.052, y: c.y - S * 0.052,
                                width: S * 0.104, height: S * 0.104)).fill()

// 方案 2:层叠额度条 —— 直接映射面板里的三条进度条
case 2:
    NSGraphicsContext.current?.saveGraphicsState()
    shadow.set()
    let barW = S * 0.44, barH = S * 0.088, gap = S * 0.072
    let fills: [CGFloat] = [0.85, 0.55, 0.30]
    let startY = c.y + barH / 2 + gap
    for (i, f) in fills.enumerated() {
        let y = startY - CGFloat(i) * (barH + gap) - barH / 2
        let track = NSRect(x: c.x - barW / 2, y: y, width: barW, height: barH)
        NSColor(white: 1, alpha: 0.32).setFill()
        NSBezierPath(roundedRect: track, xRadius: barH / 2, yRadius: barH / 2).fill()
        NSColor.white.setFill()
        NSBezierPath(roundedRect: NSRect(x: track.minX, y: y, width: max(barW * f, barH), height: barH),
                     xRadius: barH / 2, yRadius: barH / 2).fill()
    }
    NSGraphicsContext.current?.restoreGraphicsState()

// 方案 3:阶梯信号条 —— 四根递增竖条,像信号/用量柱状图
default:
    NSGraphicsContext.current?.saveGraphicsState()
    shadow.set()
    let n = 4, bw = S * 0.082, gap = S * 0.052
    let heights: [CGFloat] = [0.16, 0.26, 0.36, 0.48].map { $0 * S }
    let totalW = CGFloat(n) * bw + CGFloat(n - 1) * gap
    let baseY = c.y - S * 0.215
    for i in 0..<n {
        let x = c.x - totalW / 2 + CGFloat(i) * (bw + gap)
        let r = NSRect(x: x, y: baseY, width: bw, height: heights[i])
        // 最后一根用实白,前面几根略透,呈现"已用/剩余"的层次
        NSColor(white: 1, alpha: i == n - 1 ? 1.0 : 0.55 + CGFloat(i) * 0.15).setFill()
        NSBezierPath(roundedRect: r, xRadius: bw / 2, yRadius: bw / 2).fill()
    }
    NSGraphicsContext.current?.restoreGraphicsState()
}

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("icon written: \(out) (variant \(variant))")
