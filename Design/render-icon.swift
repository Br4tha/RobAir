// render-icon.swift : rend Design/AppIcon.svg en PNG pour l'AppIcon (iOS + Mac).
// Usage : swift Design/render-icon.swift <AppIcon.svg> <dossier AppIcon.appiconset>
// iOS : 1024 carré plein, sans alpha (le système arrondit). Mac : gabarit macOS (squircle 824 px
// centré + ombre, fond transparent), car macOS 14/15 n'arrondit pas les icônes lui-même.
import AppKit

let args = CommandLine.arguments
guard args.count == 3, let svg = NSImage(contentsOf: URL(fileURLWithPath: args[1])) else {
    fatalError("usage: render-icon.swift AppIcon.svg AppIcon.appiconset")
}
let out = URL(fileURLWithPath: args[2])

func bitmap(_ size: Int, alpha: Bool, draw: (CGContext) -> Void) -> CGImage {
    let info = alpha ? CGImageAlphaInfo.premultipliedLast : CGImageAlphaInfo.noneSkipLast
    let cg = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                       space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info.rawValue)!
    cg.interpolationQuality = .high
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: false)
    draw(cg)
    NSGraphicsContext.restoreGraphicsState()
    return cg.makeImage()!
}

func save(_ image: CGImage, _ name: String) {
    let url = out.appendingPathComponent(name) as CFURL
    let dest = CGImageDestinationCreateWithURL(url, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    precondition(CGImageDestinationFinalize(dest))
}

// iOS : 1024, opaque.
save(bitmap(1024, alpha: false) { _ in
    svg.draw(in: NSRect(x: 0, y: 0, width: 1024, height: 1024))
}, "AppIcon-1024.png")

// Mac : gabarit 1024 (corps 824 à 100 px du bord, rayon ~185), décliné en 10 tailles.
for (points, scale) in [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2)] {
    let px = points * scale
    let k = CGFloat(px) / 1024
    let rep = bitmap(px, alpha: true) { cg in
        let body = CGRect(x: 100 * k, y: 100 * k, width: 824 * k, height: 824 * k)
        let path = CGPath(roundedRect: body, cornerWidth: 185 * k, cornerHeight: 185 * k, transform: nil)
        cg.saveGState()
        cg.setShadow(offset: CGSize(width: 0, height: -10 * k), blur: 24 * k,
                     color: NSColor.black.withAlphaComponent(0.3).cgColor)
        cg.addPath(path); cg.setFillColor(NSColor(srgbRed: 0.04, green: 0.44, blue: 0.88, alpha: 1).cgColor); cg.fillPath()
        cg.restoreGState()
        cg.addPath(path); cg.clip()
        svg.draw(in: body)
    }
    save(rep, "AppIcon-mac-\(points)@\(scale)x.png")
}
print("ok")
