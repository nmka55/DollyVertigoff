// App Store creative assets (iOS 27 and later) for Dolly Vertigoff (D-159).
//
//   swiftc -O -swift-version 5 Marketing/StoreAssets.swift -o build/store-assets
//   build/store-assets <folder with the takes> <screen recording.MP4> Marketing/Output
//
// Product page header: 3840 × 1646 PNG, key artwork inside the centred 1646 × 661 safe area.
// Search results: 3840 × 2560 PNG, key content inside the centred 2168 × 1030 safe area.
// No alpha, no prices, URLs or other platforms' logos (Apple's creative asset guidance).
// A second copy of each, "-safe-area-check", outlines the safe area for review only.

import AVFoundation
import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let takes = URL(fileURLWithPath: CommandLine.arguments[1])
let recording = URL(fileURLWithPath: CommandLine.arguments[2])
let output = URL(fileURLWithPath: CommandLine.arguments[3])

let takeToast = "take-3932033D-C72B-40FE-A917-5E1E01DA2B8D.mov"
let yellow = NSColor(srgbRed: 1, green: 213 / 255, blue: 0, alpha: 1)
let grey = NSColor(srgbRed: 161 / 255, green: 161 / 255, blue: 166 / 255, alpha: 1)

// MARK: Helpers

func frames(of url: URL, at times: [Double]) -> [CGImage] {
    let generator = AVAssetImageGenerator(asset: AVURLAsset(url: url))
    generator.appliesPreferredTrackTransform = true
    generator.requestedTimeToleranceBefore = .zero
    generator.requestedTimeToleranceAfter = .zero
    var images: [CGImage] = []
    let done = DispatchSemaphore(value: 0)
    Task {
        for t in times {
            guard let image = try? await generator.image(at: CMTime(seconds: t, preferredTimescale: 600)).image else {
                fatalError("no frame at \(t) s in \(url.lastPathComponent)")
            }
            images.append(image)
        }
        done.signal()
    }
    done.wait()
    return images
}

/// A black canvas with top-left based helpers.
final class Canvas {
    let width: Int, height: Int
    let ctx: CGContext

    init(width: Int, height: Int) {
        self.width = width
        self.height = height
        ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        ctx.setFillColor(CGColor(gray: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        ctx.interpolationQuality = .high
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
    }

    func flip(_ r: CGRect) -> CGRect { CGRect(x: r.minX, y: CGFloat(height) - r.maxY, width: r.width, height: r.height) }

    /// Draws `image` filling `rect` (top-left based). The part used is `source` (default: the
    /// whole image), cut to the rect's shape, enlarged by `zoom`, and placed by `focusX`/`focusY`
    /// (0 = left/top, 1 = right/bottom).
    func fill(_ image: CGImage, in rect: CGRect, source: CGRect? = nil, zoom: CGFloat = 1,
              focusX: CGFloat = 0.5, focusY: CGFloat = 0.5, cornerRadius: CGFloat = 0) {
        let base = source ?? CGRect(x: 0, y: 0, width: image.width, height: image.height)
        let baseAspect = base.width / base.height, rectAspect = rect.width / rect.height
        var size = baseAspect > rectAspect ? CGSize(width: base.height * rectAspect, height: base.height)
                                           : CGSize(width: base.width, height: base.width / rectAspect)
        size = CGSize(width: size.width / zoom, height: size.height / zoom)
        let crop = CGRect(x: base.minX + (base.width - size.width) * focusX, y: base.minY + (base.height - size.height) * focusY,
                          width: size.width, height: size.height)
        let piece = image.cropping(to: crop.integral)!
        ctx.saveGState()
        if cornerRadius > 0 {
            ctx.addPath(CGPath(roundedRect: flip(rect), cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil))
            ctx.clip()
        }
        ctx.draw(piece, in: flip(rect))
        ctx.restoreGState()
    }

    /// A vertical fade to black over `rect` (top-left based), from clear at `from` to `alpha` at `to`.
    func shade(_ rect: CGRect, topAlpha: CGFloat, bottomAlpha: CGFloat) {
        let colors = [CGColor(gray: 0, alpha: topAlpha), CGColor(gray: 0, alpha: bottomAlpha)] as CFArray
        let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: colors, locations: [0, 1])!
        let r = flip(rect)
        ctx.saveGState()
        ctx.clip(to: r)
        ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: r.maxY), end: CGPoint(x: 0, y: r.minY), options: [])
        ctx.restoreGState()
    }

    func outline(_ rect: CGRect, cornerRadius: CGFloat, width: CGFloat, alpha: CGFloat) {
        ctx.setStrokeColor(CGColor(gray: 1, alpha: alpha))
        ctx.setLineWidth(width)
        ctx.addPath(CGPath(roundedRect: flip(rect).insetBy(dx: width / 2, dy: width / 2), cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil))
        ctx.strokePath()
    }

    @discardableResult
    func text(_ string: NSAttributedString, x: CGFloat, top: CGFloat, width: CGFloat) -> CGFloat {
        let h = ceil(string.boundingRect(with: CGSize(width: width, height: 10_000), options: [.usesLineFragmentOrigin, .usesFontLeading]).height)
        string.draw(with: flip(CGRect(x: x, y: top, width: width, height: h)), options: [.usesLineFragmentOrigin, .usesFontLeading])
        return h
    }

    func save(_ name: String, safeArea: CGRect) {
        try? FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        write(ctx.makeImage()!, to: output.appending(path: name + ".png"))
        // Review copy: the safe area outlined in yellow.
        ctx.setStrokeColor(yellow.cgColor)
        ctx.setLineWidth(8)
        ctx.setLineDash(phase: 0, lengths: [40, 24])
        ctx.stroke(flip(safeArea))
        write(ctx.makeImage()!, to: output.appending(path: name + "-safe-area-check.png"))
    }

    private func write(_ image: CGImage, to url: URL) {
        let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { fatalError("cannot write \(url.path)") }
    }
}

func attributed(_ source: String, size: CGFloat, weight: NSFont.Weight, color: NSColor, alignment: NSTextAlignment) -> NSAttributedString {
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = alignment
    paragraph.lineHeightMultiple = weight == .bold ? 0.95 : 1.12
    let font = NSFont.systemFont(ofSize: size, weight: weight)
    let result = NSMutableAttributedString()
    for (index, part) in source.components(separatedBy: "**").enumerated() {
        result.append(NSAttributedString(string: part, attributes: [
            .font: font, .foregroundColor: index % 2 == 1 ? yellow : color, .paragraphStyle: paragraph,
            .kern: weight == .bold ? -size * 0.015 : 0,
        ]))
    }
    return result
}

// MARK: Product page header

/// Nine slices of one take, in order: the subject keeps its size while the background changes.
func header() {
    let c = Canvas(width: 3840, height: 1646)
    let count = 9, gap: CGFloat = 10
    let times = (0..<count).map { 0.05 + 2.85 * Double($0) / Double(count - 1) }
    let images = frames(of: takes.appending(path: takeToast), at: times)
    let sliceWidth = (CGFloat(c.width) - gap * CGFloat(count - 1)) / CGFloat(count)
    for (index, image) in images.enumerated() {
        let rect = CGRect(x: CGFloat(index) * (sliceWidth + gap), y: 0, width: sliceWidth, height: CGFloat(c.height))
        // The subject sits about 61 % down the frame; this crop puts it in the safe area's middle.
        c.fill(image, in: rect, zoom: 1.28, focusX: 0.5, focusY: 1)
    }
    // A soft fade at the bottom, where the App Store places the app's name.
    c.shade(CGRect(x: 0, y: CGFloat(c.height) * 0.62, width: CGFloat(c.width), height: CGFloat(c.height) * 0.38), topAlpha: 0, bottomAlpha: 0.55)
    c.save("Header-3840x1646", safeArea: CGRect(x: 1097, y: 493, width: 1646, height: 661))
}

// MARK: Search results

/// The headline beside two windows onto the app: a take being recorded, and its result in the
/// Preview sheet, both from the screen recording.
func searchResult() {
    let c = Canvas(width: 3840, height: 2560)
    let safe = CGRect(x: 836, y: 765, width: 2168, height: 1030)
    let shots = frames(of: recording, at: [187.2, 194.6])  // recording with the bars; Preview sheet

    // Windows: tall enough to reach past the safe area, the subject at its middle. The result
    // overlaps the recording, lower and to the right, like a card laid on top.
    let windowHeight: CGFloat = 1300
    let windowWidth = windowHeight * 9 / 16
    // The camera picture (or the Preview sheet) only: below the top band, above the bottom band.
    let screenArea = CGRect(x: 0, y: 158, width: 1170, height: 2080)
    let step = CGPoint(x: windowWidth * 0.62, y: 90)
    let windowsRight = safe.maxX + 40
    let windowsLeft = windowsRight - (windowWidth + step.x)
    let windowTop = safe.midY - (windowHeight + step.y) / 2
    for (index, shot) in shots.enumerated() {
        let rect = CGRect(x: windowsLeft + CGFloat(index) * step.x, y: windowTop + CGFloat(index) * step.y,
                          width: windowWidth, height: windowHeight)
        if index > 0 {  // a dark edge, so the top window stands off the one under it
            c.ctx.setFillColor(CGColor(gray: 0, alpha: 1))
            c.ctx.addPath(CGPath(roundedRect: c.flip(rect.insetBy(dx: -14, dy: -14)), cornerWidth: 94, cornerHeight: 94, transform: nil))
            c.ctx.fillPath()
        }
        // The middle of the screen, from just under the top band to above the bottom controls.
        c.fill(shot, in: rect, source: screenArea, cornerRadius: 80)
        c.outline(rect, cornerRadius: 80, width: 4, alpha: 0.18)
    }

    // Text inside the safe area, left of the windows.
    let textLeft = safe.minX, textWidth = windowsLeft - 100 - safe.minX
    let title = attributed("Create the\n**vertigo**\neffect.", size: 160, weight: .bold, color: .white, alignment: .left)
    let line = attributed("Set Start and End, then walk.\nThe zoom runs by itself.", size: 76, weight: .regular, color: grey, alignment: .left)
    let titleHeight = title.boundingRect(with: CGSize(width: textWidth, height: 10_000), options: [.usesLineFragmentOrigin, .usesFontLeading]).height
    let lineHeight = line.boundingRect(with: CGSize(width: textWidth, height: 10_000), options: [.usesLineFragmentOrigin, .usesFontLeading]).height
    let block = titleHeight + 56 + lineHeight
    var top = safe.midY - block / 2
    top += c.text(title, x: textLeft, top: top, width: textWidth)
    top += 56
    c.text(line, x: textLeft, top: top, width: textWidth)
    if top + lineHeight > safe.maxY + 1 { print("error: the text leaves the safe area"); exit(1) }
    c.save("SearchResult-3840x2560", safeArea: safe)
}

header()
searchResult()
print("written to \(output.path)")
