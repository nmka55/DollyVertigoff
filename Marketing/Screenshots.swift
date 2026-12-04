// App Store screenshots for Dolly Vertigoff (D-158).
//
//   swiftc -O Marketing/Screenshots.swift -o build/screenshots
//   build/screenshots <folder with the app screenshots and takes> Marketing/Output
//
// Each screenshot is a black page with a headline (one word in the app's yellow), a short
// line under it, and real parts of the app: cards cropped from 1170 × 2532 screenshots of the
// app, or frames from takes recorded with it. Rendered at Apple's sizes: iPhone 6.9" and 6.3",
// iPad 13". PNG without transparency, as App Store Connect requires.

import AVFoundation
import AppKit
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

// MARK: Inputs

let input = URL(fileURLWithPath: CommandLine.arguments[1])
let output = URL(fileURLWithPath: CommandLine.arguments[2])

/// The app screenshots (1170 × 2532, an iPhone at 3×) by what they show.
enum Shot: String {
    case format = "0DC9E345-DE0D-4F84-951C-BB7AE6D5B288"
    case countdown = "1C64B51F-22E9-4DA5-B668-8B49813B9207"
    case duration = "4B123ABE-DA5B-440B-8489-A8DD419D9250"
    case focus = "5EBDB42D-1AE1-4473-B9DE-7120A8B5E857"
    case guide = "6E18305D-DD02-4834-89AE-3951ECB2F903"
    case exposureManual = "8E63F5C6-DF41-4E9F-9C75-5D6D73DC909F"
    case panel = "1898CCFC-CC7F-465F-A417-9A02BDC9E964"
    case stabilization = "D34D7E5D-39B4-45DB-8BB8-EC764D25942F"
    case whiteBalance = "E11578AA-8AF1-4EEC-99BB-9502B6C916BA"
}

let takeToast = "take-3932033D-C72B-40FE-A917-5E1E01DA2B8D.mov"
let takePhone = "take-A37513A8-7698-46D1-A4D6-89B765050104.mov"

// MARK: Look

let black = CGColor(gray: 0, alpha: 1)
let white = NSColor.white
let grey = NSColor(srgbRed: 161 / 255, green: 161 / 255, blue: 166 / 255, alpha: 1)  // Apple's secondary grey
let yellow = NSColor(srgbRed: 1, green: 213 / 255, blue: 0, alpha: 1)               // the app's accent

/// Sizes in pixels, and the layout scale against the 1320 px wide design.
struct Canvas {
    let name: String
    let width: Int
    let height: Int
    var isPad: Bool { Double(width) / Double(height) > 0.6 }
    /// Text and margins scale with the width; on iPad, a little less, so text stays in proportion.
    var unit: CGFloat { isPad ? CGFloat(width) / 1320 * 0.8 : CGFloat(width) / 1320 }
}

let canvases = [
    Canvas(name: "iPhone-6.9in-1320x2868", width: 1320, height: 2868),
    Canvas(name: "iPhone-6.3in-1206x2622", width: 1206, height: 2622),
    Canvas(name: "iPad-13in-2064x2752", width: 2064, height: 2752),
]

// MARK: Pieces

enum Visual {
    /// Cards alone, stacked.
    case cards([Shot])
    /// A rounded window onto the app screen: the card with the camera picture above it.
    case screen(Shot)
    /// Two frames of a take, staggered, with a label under each.
    case frames(take: String, times: [Double], labels: [String])
}

struct Page {
    let file: String
    /// The headline; the word between ** is yellow.
    let headline: String
    let line: String
    let visual: Visual
}

let pages = [
    Page(file: "01-vertigo-effect", headline: "Create the **vertigo** effect.",
         line: "Set where the zoom starts and ends, then walk. The zoom runs by itself.",
         visual: .frames(take: takeToast, times: [0.05, 2.95], labels: ["START", "END"])),
    Page(file: "02-subject-stays", headline: "Your subject **stays**.\nThe world moves.",
         line: "An even zoom from the first frame to the last, recorded in up to 4K.",
         visual: .frames(take: takePhone, times: [0.05, 3.4], labels: ["START", "END"])),
    Page(file: "03-every-control", headline: "Every **control**.\nFrom minute one.",
         line: "Format, focus, exposure, white balance, stabilization and guides. Nothing locked away.",
         visual: .screen(.panel)),
    Page(file: "04-format", headline: "Pick your **format**.",
         line: "Resolution, frame rate, HDR or P3 color, and codec, as far as your iPhone goes.",
         visual: .screen(.format)),
    Page(file: "05-stabilization", headline: "Bring your own **gimbal**.",
         line: "Turn stabilization off for your gimbal, or use any mode your iPhone offers.",
         visual: .screen(.stabilization)),
    Page(file: "06-manual", headline: "**Manual** when you want it.",
         line: "Focus, ISO and shutter, and white balance in kelvin.",
         visual: .cards([.focus, .exposureManual, .whiteBalance])),
    Page(file: "07-guides", headline: "Frame it **right**.",
         line: "Rule of Thirds, Golden Ratio, or the outline of your first frame to keep the subject in place.",
         visual: .screen(.guide)),
    Page(file: "08-pace", headline: "Set the **pace**.",
         line: "Takes from 1 to 20 seconds, with a 3, 5 or 10 second countdown.",
         visual: .cards([.duration, .countdown])),
]

// MARK: Loading

func loadImage(_ url: URL) -> CGImage {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { fatalError("cannot read \(url.path)") }
    return image
}

func frame(of take: String, at seconds: Double) -> CGImage {
    let asset = AVURLAsset(url: input.appending(path: take))
    let generator = AVAssetImageGenerator(asset: asset)
    generator.appliesPreferredTrackTransform = true
    generator.requestedTimeToleranceBefore = .zero
    generator.requestedTimeToleranceAfter = .zero
    var result: CGImage?
    let done = DispatchSemaphore(value: 0)
    Task {
        result = try? await generator.image(at: CMTime(seconds: seconds, preferredTimescale: 600)).image
        done.signal()
    }
    done.wait()
    guard let result else { fatalError("no frame at \(seconds) s in \(take)") }
    return result
}

/// RGBA bytes of an image, top row first.
func pixels(_ image: CGImage) -> (data: [UInt8], width: Int) {
    let w = image.width, h = image.height
    var data = [UInt8](repeating: 0, count: w * h * 4)
    let ctx = CGContext(data: &data, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    return (data, w)
}

/// The card at the bottom of an app screenshot, cut to its rounded shape. Measured geometry at
/// 3×: the card spans x 24…1146 and ends 24 px above the bottom, with 132 px corners. Its top is
/// found by walking up a column near the right edge while the pixels are the card's grey (31).
func screenshot(_ shot: Shot) -> CGImage {
    let image = loadImage(input.appending(path: shot.rawValue + ".png"))
    precondition(image.width == 1170 && image.height == 2532, "unexpected size for \(shot)")
    return image
}

/// The top edge of the card in an app screenshot, in pixels from the top.
func cardTop(in image: CGImage, _ shot: Shot) -> Int {
    let (data, width) = pixels(image)
    func isCard(_ x: Int, _ y: Int) -> Bool {
        let i = (y * width + x) * 4
        return (0..<3).allSatisfy { abs(Int(data[i + $0]) - 31) <= 4 }
    }
    let probeX = 1100, cornerDrop = 32  // the corner arc is 32 px lower at x = 1100
    var y = 2300  // well inside the card, above its rounded bottom corner
    precondition(isCard(probeX, y), "no card found in \(shot)")
    while y > 1000, isCard(probeX, y - 1) { y -= 1 }
    return y - cornerDrop - 2
}

func card(from shot: Shot) -> CGImage {
    let image = screenshot(shot)
    let top = cardTop(in: image, shot), bottom = 2508, left = 24, right = 1146
    let rect = CGRect(x: left, y: top, width: right - left, height: bottom - top)
    let cropped = image.cropping(to: rect)!

    // Cut to the card's rounded shape, so no camera picture shows at the corners.
    let w = cropped.width, h = cropped.height
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let shape = CGPath(roundedRect: CGRect(x: 0, y: 0, width: w, height: h).insetBy(dx: 1.5, dy: 1.5),
                       cornerWidth: 134, cornerHeight: 134, transform: nil)
    ctx.addPath(shape)
    ctx.clip()
    ctx.draw(cropped, in: CGRect(x: 0, y: 0, width: w, height: h))
    return ctx.makeImage()!
}

// MARK: Drawing

/// A page being drawn; positions are measured from the top, in pixels.
final class Drawing {
    let canvas: Canvas
    let ctx: CGContext

    init(_ canvas: Canvas) {
        self.canvas = canvas
        ctx = CGContext(data: nil, width: canvas.width, height: canvas.height, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        ctx.setFillColor(black)
        ctx.fill(CGRect(x: 0, y: 0, width: canvas.width, height: canvas.height))
        ctx.interpolationQuality = .high
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
    }

    var H: CGFloat { CGFloat(canvas.height) }

    /// Draws centred text from `top`; returns its height.
    @discardableResult
    func text(_ string: NSAttributedString, top: CGFloat, width: CGFloat) -> CGFloat {
        let bounds = string.boundingRect(with: CGSize(width: width, height: 10_000), options: [.usesLineFragmentOrigin, .usesFontLeading])
        let height = ceil(bounds.height)
        let x = (CGFloat(canvas.width) - width) / 2
        string.draw(with: CGRect(x: x, y: H - top - height, width: width, height: height), options: [.usesLineFragmentOrigin, .usesFontLeading])
        return height
    }

    func image(_ image: CGImage, in rect: CGRect, cornerRadius: CGFloat = 0) {
        let flipped = CGRect(x: rect.minX, y: H - rect.maxY, width: rect.width, height: rect.height)
        ctx.saveGState()
        if cornerRadius > 0 {
            ctx.addPath(CGPath(roundedRect: flipped, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil))
            ctx.clip()
        }
        ctx.draw(image, in: flipped)
        ctx.restoreGState()
    }

    /// A thin light edge around a rounded window, like the rim of the app's cards.
    func outline(_ rect: CGRect, cornerRadius: CGFloat, width: CGFloat) {
        let flipped = CGRect(x: rect.minX, y: H - rect.maxY, width: rect.width, height: rect.height).insetBy(dx: width / 2, dy: width / 2)
        ctx.setStrokeColor(CGColor(gray: 1, alpha: 0.18))
        ctx.setLineWidth(width)
        ctx.addPath(CGPath(roundedRect: flipped, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil))
        ctx.strokePath()
    }

    func save(to url: URL) {
        let image = ctx.makeImage()!
        let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { fatalError("cannot write \(url.path)") }
    }
}

func headline(_ source: String, size: CGFloat) -> NSAttributedString {
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    paragraph.lineHeightMultiple = 0.95
    let font = NSFont.systemFont(ofSize: size, weight: .bold)
    let result = NSMutableAttributedString()
    for (index, part) in source.components(separatedBy: "**").enumerated() {
        result.append(NSAttributedString(string: part, attributes: [
            .font: font, .foregroundColor: index % 2 == 1 ? yellow : white,
            .paragraphStyle: paragraph, .kern: -size * 0.015,
        ]))
    }
    return result
}

func subline(_ string: String, size: CGFloat) -> NSAttributedString {
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    paragraph.lineHeightMultiple = 1.1
    return NSAttributedString(string: string, attributes: [
        .font: NSFont.systemFont(ofSize: size, weight: .regular), .foregroundColor: grey, .paragraphStyle: paragraph,
    ])
}

func label(_ string: String, size: CGFloat) -> NSAttributedString {
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center
    return NSAttributedString(string: string, attributes: [
        .font: NSFont.systemFont(ofSize: size, weight: .semibold), .foregroundColor: yellow,
        .paragraphStyle: paragraph, .kern: size * 0.12,
    ])
}

// MARK: Pages

var cardCache: [Shot: CGImage] = [:]
var frameCache: [String: CGImage] = [:]

func render(_ page: Page, on canvas: Canvas) {
    let d = Drawing(canvas)
    let u = canvas.unit
    let W = CGFloat(canvas.width), Hc = CGFloat(canvas.height)
    let textWidth = W - 2 * 90 * u

    var y = (canvas.isPad ? 170 : 210) * u
    y += d.text(headline(page.headline, size: 112 * u), top: y, width: textWidth)
    y += 34 * u
    y += d.text(subline(page.line, size: 46 * u), top: y, width: min(textWidth, 1100 * u))
    y += (canvas.isPad ? 110 : 100) * u

    let bottomMargin = 110 * u
    let area = CGRect(x: 0, y: y, width: W, height: Hc - y - bottomMargin)

    switch page.visual {
    case .cards(let shots):
        let images = shots.map { shot in cardCache[shot] ?? { let c = card(from: shot); cardCache[shot] = c; return c }() }
        let gap = 36 * u
        let naturalWidth = CGFloat(images.map(\.width).max()!)
        let naturalHeight = CGFloat(images.map(\.height).reduce(0, +)) + gap * CGFloat(images.count - 1)
        // As wide as the text column at most, never enlarged more than 20 %, and fitting the area.
        let scale = min(min(textWidth + 40 * u, area.width) / naturalWidth, area.height / naturalHeight, 1.2)
        let totalHeight = CGFloat(images.map(\.height).reduce(0, +)) * scale + gap * CGFloat(images.count - 1)
        var top = area.minY + max(0, (area.height - totalHeight) / 2) * 0.6
        for image in images {
            let w = CGFloat(image.width) * scale, h = CGFloat(image.height) * scale
            d.image(image, in: CGRect(x: (W - w) / 2, y: top, width: w, height: h))
            top += h + gap
        }
    case .screen(let shot):
        let image = screenshot(shot)
        // As wide as the text column (never enlarged), and as tall as the area allows, keeping
        // the bottom of the screen: the card, with as much of the camera picture above it as fits.
        let scale = min((textWidth + 40 * u) / CGFloat(image.width), 1)
        let pictureTop = 158  // the black band above the camera picture ends here
        let cropHeight = min(Int(area.height / scale), image.height - pictureTop)
        let crop = image.cropping(to: CGRect(x: 0, y: image.height - cropHeight, width: image.width, height: cropHeight))!
        let w = CGFloat(crop.width) * scale, h = CGFloat(crop.height) * scale
        let rect = CGRect(x: (W - w) / 2, y: area.minY + (area.height - h) / 2, width: w, height: h)
        d.image(crop, in: rect, cornerRadius: 64 * u)
        d.outline(rect, cornerRadius: 64 * u, width: 2 * u)
    case .frames(let take, let times, let labels):
        let images = times.map { t in
            let key = "\(take)@\(t)"
            return frameCache[key] ?? { let f = frame(of: take, at: t); frameCache[key] = f; return f }()
        }
        let gap = 30 * u
        let labelHeight = 90 * u
        let aspect = CGFloat(images[0].height) / CGFloat(images[0].width)
        let maxWidth = (min(area.width - 2 * 56 * u, canvas.isPad ? 1500 * u : .infinity) - gap) / 2
        let width = min(maxWidth, (area.height - labelHeight) / aspect)
        let height = width * aspect
        let left = (W - (2 * width + gap)) / 2
        // Staggered: the second frame lower, so the pair fills the height.
        let stagger = min(height * 0.3, max(0, area.height - labelHeight - height))
        let top = area.minY + max(0, (area.height - labelHeight - height - stagger) / 2)
        for (index, image) in images.enumerated() {
            let x = left + CGFloat(index) * (width + gap)
            let top = top + stagger * CGFloat(index)
            d.image(image, in: CGRect(x: x, y: top, width: width, height: height), cornerRadius: 44 * u)
            let attributed = label(labels[index], size: 40 * u)
            let size = attributed.size()
            attributed.draw(at: CGPoint(x: x + (width - size.width) / 2, y: Hc - (top + height + 30 * u) - size.height))
        }
    }
    let folder = output.appending(path: canvas.name)
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    d.save(to: folder.appending(path: page.file + ".png"))
}

for canvas in canvases {
    for page in pages { render(page, on: canvas) }
    print("\(canvas.name): \(pages.count) screenshots")
}
