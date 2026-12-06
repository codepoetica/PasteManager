import AppKit

// Generates Resources/AppIcon.icns from the approved design geometry
// (spec: docs/superpowers/specs/2026-12-06-ui-dock-icon-design.md — icon
// concept A "clipboard + highlighted list", blue gradient).
// Run from anywhere: `swift Scripts/make_icon.swift`; paths resolve
// relative to this file.

let root = URL(fileURLWithPath: (#filePath as NSString).deletingLastPathComponent)
    .deletingLastPathComponent()
let iconsetURL = URL(fileURLWithPath: "/tmp/PasteManager.iconset")
let icnsURL = root.appendingPathComponent("Resources/AppIcon.icns")

let slots: [(size: Int, name: String)] = [
    (16, "icon_16x16"), (32, "icon_16x16@2x"),
    (32, "icon_32x32"), (64, "icon_32x32@2x"),
    (128, "icon_128x128"), (256, "icon_128x128@2x"),
    (256, "icon_256x256"), (512, "icon_256x256@2x"),
    (512, "icon_512x512"), (1024, "icon_512x512@2x"),
]

func hexColor(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(
        calibratedRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

// All geometry is authored on the 1024-pt design canvas and scaled by S/1024.
func renderPNG(size S: Int) -> Data? {
    let s = CGFloat(S)
    let scale = s / 1024.0

    // Apple macOS icon grid: the artwork occupies 824/1024 of the canvas,
    // centered, with a transparent margin so Dock/Finder/Launchpad align it
    // with every other app's icon.
    let artwork = 824.0 * scale
    let inset = (s - artwork) / 2

    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: S,
        pixelsHigh: S,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ) else { return nil }

    NSGraphicsContext.saveGraphicsState()
    guard let context = NSGraphicsContext(bitmapImageRep: rep) else {
        NSGraphicsContext.restoreGraphicsState()
        return nil
    }
    NSGraphicsContext.current = context
    let cg = context.cgContext

    // Background squircle with the top-left → bottom-right gradient.
    let canvasRect = NSRect(x: inset, y: inset, width: artwork, height: artwork)
    let squircle = NSBezierPath(
        roundedRect: canvasRect,
        xRadius: 0.225 * artwork,
        yRadius: 0.225 * artwork
    )
    squircle.addClip()
    let gradient = CGGradient(
        colorsSpace: CGColorSpaceCreateDeviceRGB(),
        colors: [hexColor(0x5C9DFF).cgColor, hexColor(0x2F66E8).cgColor] as CFArray,
        locations: [0, 1]
    )!
    cg.drawLinearGradient(
        gradient,
        start: CGPoint(x: inset, y: inset + artwork),
        end: CGPoint(x: inset + artwork, y: inset),
        options: []
    )

    // White clipboard board, centered.
    let boardWidth = 0.62 * artwork
    let boardHeight = 0.72 * artwork
    let boardX = inset + (artwork - boardWidth) / 2
    let boardY = inset + (artwork - boardHeight) / 2
    let boardRect = NSRect(x: boardX, y: boardY, width: boardWidth, height: boardHeight)
    let board = NSBezierPath(
        roundedRect: boardRect,
        xRadius: 0.14 * boardWidth,
        yRadius: 0.14 * boardWidth
    )
    NSColor.white.setFill()
    board.fill()

    // Clip tab: top-centered, half-embedded in the board's top edge.
    let tabWidth = 0.34 * boardWidth
    let tabHeight = 0.16 * boardHeight
    let tabRadius = 6.0 * scale
    let tabRect = NSRect(
        x: boardX + (boardWidth - tabWidth) / 2,
        y: boardY + boardHeight - tabHeight / 2,
        width: tabWidth,
        height: tabHeight
    )
    NSBezierPath(roundedRect: tabRect, xRadius: tabRadius, yRadius: tabRadius).fill()

    // Three history lines; line 1 is the highlighted current entry.
    let lineWidth = boardWidth - 2 * (0.16 * boardWidth)
    let lineHeight = 0.09 * boardHeight
    let lineRadius = lineHeight / 2
    let topOffsets: [CGFloat] = [0.24, 0.44, 0.64]
    let lineColors: [NSColor] = [hexColor(0x0A6EE8), hexColor(0xC9D6EE), hexColor(0xC9D6EE)]
    for (index, topOffset) in topOffsets.enumerated() {
        let y = boardY + boardHeight - topOffset * boardHeight - lineHeight
        let rect = NSRect(x: boardX + 0.16 * boardWidth, y: y, width: lineWidth, height: lineHeight)
        lineColors[index].setFill()
        NSBezierPath(roundedRect: rect, xRadius: lineRadius, yRadius: lineRadius).fill()
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])
}

do {
    try FileManager.default.removeItem(at: iconsetURL)
} catch { /* fresh iconset is fine */ }
try FileManager.default.createDirectory(at: iconsetURL, withIntermediateDirectories: true)

for slot in slots {
    guard let png = renderPNG(size: slot.size) else {
        fputs("failed to render \(slot.name)\n", stderr)
        exit(1)
    }
    try png.write(to: iconsetURL.appendingPathComponent("\(slot.name).png"))
}

let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
process.arguments = ["-c", "icns", iconsetURL.path, "-o", icnsURL.path]
try process.run()
process.waitUntilExit()
guard process.terminationStatus == 0 else {
    fputs("iconutil failed with status \(process.terminationStatus)\n", stderr)
    exit(1)
}
print("Wrote \(icnsURL.path)")
