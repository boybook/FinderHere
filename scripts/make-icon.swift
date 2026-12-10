// 生成 FinderHere 的 App 图标（1024×1024 PNG）
// 用法：swift scripts/make-icon.swift <output.png>
// 设计：macOS 圆角方形网格（824pt 主体 + 投影），蓝色渐变底，白色文件夹，文件夹上是提示符 ">_"。
import AppKit
import CoreGraphics

let size: CGFloat = 1024
let output = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.png"

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: Int(size), height: Int(size), bitsPerComponent: 8,
                    bytesPerRow: 0, space: cs,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
// 让坐标系 y 轴向下，便于按设计稿思考
ctx.translateBy(x: 0, y: size)
ctx.scaleBy(x: 1, y: -1)

// MARK: 底板（Apple 图标网格：824×824，圆角约 185）
let body = CGRect(x: 100, y: 100, width: 824, height: 824)
let bodyPath = CGPath(roundedRect: body, cornerWidth: 185, cornerHeight: 185, transform: nil)

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: 12), blur: 28, color: color(0x000000, 0.28))
ctx.addPath(bodyPath)
ctx.setFillColor(color(0x1E6FF0))
ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(bodyPath)
ctx.clip()
let bg = CGGradient(colorsSpace: cs,
                    colors: [color(0x5CC4FF), color(0x2F86F6), color(0x1A5BD8)] as CFArray,
                    locations: [0, 0.55, 1])!
ctx.drawLinearGradient(bg, start: CGPoint(x: 512, y: 100), end: CGPoint(x: 512, y: 924), options: [])
// 顶部高光
let gloss = CGGradient(colorsSpace: cs,
                       colors: [color(0xFFFFFF, 0.28), color(0xFFFFFF, 0)] as CFArray,
                       locations: [0, 1])!
ctx.drawRadialGradient(gloss, startCenter: CGPoint(x: 512, y: 60), startRadius: 0,
                       endCenter: CGPoint(x: 512, y: 60), endRadius: 560, options: [])
ctx.restoreGState()

// 底板内描边，增加玻璃质感
ctx.saveGState()
ctx.addPath(CGPath(roundedRect: body.insetBy(dx: 2, dy: 2), cornerWidth: 183, cornerHeight: 183, transform: nil))
ctx.setStrokeColor(color(0xFFFFFF, 0.25))
ctx.setLineWidth(4)
ctx.strokePath()
ctx.restoreGState()

// MARK: 文件夹
func folderBackPath() -> CGPath {
    // 带标签页的后片
    let p = CGMutablePath()
    let r: CGFloat = 36
    let left: CGFloat = 232, right: CGFloat = 792, top: CGFloat = 300, bottom: CGFloat = 720
    let tabRight: CGFloat = 450, tabTop: CGFloat = 262
    p.move(to: CGPoint(x: left, y: tabTop + r))
    p.addArc(tangent1End: CGPoint(x: left, y: tabTop), tangent2End: CGPoint(x: left + r, y: tabTop), radius: r)
    p.addLine(to: CGPoint(x: tabRight - 30, y: tabTop))
    p.addQuadCurve(to: CGPoint(x: tabRight + 20, y: top), control: CGPoint(x: tabRight + 8, y: tabTop))
    p.addLine(to: CGPoint(x: right - r, y: top))
    p.addArc(tangent1End: CGPoint(x: right, y: top), tangent2End: CGPoint(x: right, y: top + r), radius: r)
    p.addLine(to: CGPoint(x: right, y: bottom - r))
    p.addArc(tangent1End: CGPoint(x: right, y: bottom), tangent2End: CGPoint(x: right - r, y: bottom), radius: r)
    p.addLine(to: CGPoint(x: left + r, y: bottom))
    p.addArc(tangent1End: CGPoint(x: left, y: bottom), tangent2End: CGPoint(x: left, y: bottom - r), radius: r)
    p.closeSubpath()
    return p
}

// 后片：半透明白
ctx.saveGState()
ctx.addPath(folderBackPath())
ctx.setFillColor(color(0xFFFFFF, 0.55))
ctx.fillPath()
ctx.restoreGState()

// 前片：白色，带投影
let front = CGRect(x: 232, y: 352, width: 560, height: 410)
let frontPath = CGPath(roundedRect: front, cornerWidth: 40, cornerHeight: 40, transform: nil)
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: 10), blur: 24, color: color(0x0B3A8C, 0.35))
ctx.addPath(frontPath)
ctx.setFillColor(color(0xFFFFFF))
ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(frontPath)
ctx.clip()
let frontGrad = CGGradient(colorsSpace: cs,
                           colors: [color(0xFFFFFF), color(0xE6F0FF)] as CFArray,
                           locations: [0, 1])!
ctx.drawLinearGradient(frontGrad, start: CGPoint(x: 512, y: front.minY),
                       end: CGPoint(x: 512, y: front.maxY), options: [])
ctx.restoreGState()

// MARK: 提示符 ">_"
let ink = color(0x1F5FD6)
ctx.saveGState()
ctx.setStrokeColor(ink)
ctx.setLineWidth(46)
ctx.setLineCap(.round)
ctx.setLineJoin(.round)
let cx: CGFloat = 330, cy: CGFloat = 557
ctx.move(to: CGPoint(x: cx, y: cy - 82))
ctx.addLine(to: CGPoint(x: cx + 92, y: cy))
ctx.addLine(to: CGPoint(x: cx, y: cy + 82))
ctx.strokePath()
ctx.move(to: CGPoint(x: 490, y: cy + 82))
ctx.addLine(to: CGPoint(x: 640, y: cy + 82))
ctx.strokePath()
ctx.restoreGState()

// MARK: 输出
let image = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: image)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: output))
print("wrote \(output)")
