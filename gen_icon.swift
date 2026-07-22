// 生成 App 图标: swift gen_icon.swift icon_1024.png
import AppKit

let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon_1024.png"
let S: CGFloat = 1024

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(S), pixelsHigh: Int(S),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

// 圆角方形底(macOS Big Sur 风格)
let inset: CGFloat = 100
let square = NSRect(x: inset, y: inset, width: S - 2 * inset, height: S - 2 * inset)
let base = NSBezierPath(roundedRect: square, xRadius: 185, yRadius: 185)

// Claude 品牌橙渐变
let g = NSGradient(colors: [
    NSColor(calibratedRed: 0.93, green: 0.62, blue: 0.45, alpha: 1),
    NSColor(calibratedRed: 0.85, green: 0.47, blue: 0.34, alpha: 1),
    NSColor(calibratedRed: 0.70, green: 0.33, blue: 0.22, alpha: 1),
])!
g.draw(in: base, angle: -75)

// 玻璃高光:上半透白
NSGraphicsContext.current?.saveGraphicsState()
base.addClip()
NSGradient(colors: [NSColor(white: 1, alpha: 0.30), NSColor(white: 1, alpha: 0.02)])!
    .draw(in: NSRect(x: inset, y: S / 2, width: S - 2 * inset, height: S / 2 - inset), angle: -90)
NSGraphicsContext.current?.restoreGraphicsState()

// 白色星芒(Claude 风格),带柔和投影
let shadow = NSShadow()
shadow.shadowColor = NSColor.black.withAlphaComponent(0.25)
shadow.shadowBlurRadius = 24
shadow.shadowOffset = NSSize(width: 0, height: -10)
NSGraphicsContext.current?.saveGraphicsState()
shadow.set()
NSColor.white.setStroke()
let center = NSPoint(x: S / 2, y: 590)
for i in 0..<8 {
    let a = CGFloat(i) * .pi / 4 + .pi / 8
    let p = NSBezierPath()
    p.lineWidth = 46
    p.lineCapStyle = .round
    p.move(to: NSPoint(x: center.x + cos(a) * 42, y: center.y + sin(a) * 42))
    p.line(to: NSPoint(x: center.x + cos(a) * 162, y: center.y + sin(a) * 162))
    p.stroke()
}
NSGraphicsContext.current?.restoreGraphicsState()

// 底部额度进度条
let barW: CGFloat = 470, barH: CGFloat = 54
let barRect = NSRect(x: (S - barW) / 2, y: 262, width: barW, height: barH)
NSColor(white: 1, alpha: 0.28).setFill()
NSBezierPath(roundedRect: barRect, xRadius: barH / 2, yRadius: barH / 2).fill()
NSColor.white.setFill()
NSBezierPath(roundedRect: NSRect(x: barRect.minX, y: barRect.minY, width: barW * 0.72, height: barH),
             xRadius: barH / 2, yRadius: barH / 2).fill()

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("icon written: \(out)")
