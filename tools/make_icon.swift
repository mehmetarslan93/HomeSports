import AppKit
// Kullanım: swift tools/make_icon.swift HomeSports/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png
import CoreGraphics

// 1024x1024, alfasız (App Store/iOS ikon kuralı). iOS köşeleri kendisi yuvarlar.
let size = 1024
let out = CommandLine.arguments[1]
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                    space: cs, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
let S = CGFloat(size)

// Arka plan: uygulamanın vurgu gradyanı (turuncu -> pembe), sol üstten sağ alta.
let grad = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 1.0, green: 0.52, blue: 0.22, alpha: 1),
    CGColor(red: 1.0, green: 0.20, blue: 0.42, alpha: 1),
    CGColor(red: 0.82, green: 0.12, blue: 0.48, alpha: 1)
] as CFArray, locations: [0, 0.6, 1])!
ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: S), end: CGPoint(x: S, y: 0), options: [])

// Hafif üst parlama
let glow = CGGradient(colorsSpace: cs, colors: [
    CGColor(red: 1, green: 1, blue: 1, alpha: 0.22), CGColor(red: 1, green: 1, blue: 1, alpha: 0)
] as CFArray, locations: [0, 1])!
ctx.drawRadialGradient(glow, startCenter: CGPoint(x: S * 0.3, y: S * 0.8), startRadius: 0,
                       endCenter: CGPoint(x: S * 0.3, y: S * 0.8), endRadius: S * 0.7, options: [])

let center = CGPoint(x: S / 2, y: S / 2)
let white = CGColor(red: 1, green: 1, blue: 1, alpha: 1)

// İlerleme halkası: soluk tam halka + parlak 3/4 yay, yuvarlak uçlu.
let radius = S * 0.31
let line = S * 0.085
ctx.setLineCap(.round)
ctx.setLineWidth(line)
ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.28))
ctx.addArc(center: center, radius: radius, startAngle: 0, endAngle: .pi * 2, clockwise: false)
ctx.strokePath()
ctx.setStrokeColor(white)
let start = CGFloat.pi / 2            // tepe
let end = start - .pi * 1.5           // saat yönünde 270°
ctx.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: true)
ctx.strokePath()

// Kalp (iki yay + uç), merkezde.
let h = S * 0.30
let heart = CGMutablePath()
let top = CGPoint(x: center.x, y: center.y + h * 0.28)
let bottom = CGPoint(x: center.x, y: center.y - h * 0.52)
heart.move(to: bottom)
heart.addCurve(to: CGPoint(x: center.x - h * 0.5, y: center.y + h * 0.18),
               control1: CGPoint(x: center.x - h * 0.18, y: center.y - h * 0.30),
               control2: CGPoint(x: center.x - h * 0.5, y: center.y - h * 0.08))
heart.addCurve(to: top,
               control1: CGPoint(x: center.x - h * 0.5, y: center.y + h * 0.48),
               control2: CGPoint(x: center.x - h * 0.08, y: center.y + h * 0.52))
heart.addCurve(to: CGPoint(x: center.x + h * 0.5, y: center.y + h * 0.18),
               control1: CGPoint(x: center.x + h * 0.08, y: center.y + h * 0.52),
               control2: CGPoint(x: center.x + h * 0.5, y: center.y + h * 0.48))
heart.addCurve(to: bottom,
               control1: CGPoint(x: center.x + h * 0.5, y: center.y - h * 0.08),
               control2: CGPoint(x: center.x + h * 0.18, y: center.y - h * 0.30))
heart.closeSubpath()
ctx.addPath(heart)
ctx.setFillColor(white)
ctx.fillPath()

let image = ctx.makeImage()!
let rep = NSBitmapImageRep(cgImage: image)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("ok")
