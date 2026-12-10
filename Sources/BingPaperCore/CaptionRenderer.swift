import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

public enum CaptionError: LocalizedError {
    case unreadableImage
    case renderingFailed

    public var errorDescription: String? {
        switch self {
        case .unreadableImage: "The photo could not be read."
        case .renderingFailed: "The caption could not be drawn."
        }
    }
}

/// Draws a one-line caption into the bottom-right corner of a photo, small and white
/// with a soft shadow, laid out for the screen the photo will fill.
public enum CaptionRenderer {
    /// Text size, and gaps to the right and bottom edges of the screen, in screen points.
    static let fontSize: CGFloat = 10
    static let rightMargin: CGFloat = 16
    static let bottomMargin: CGFloat = 12
    /// Screen height assumed when the screen is unknown.
    static let defaultScreenHeight: CGFloat = 1440
    /// Bump when the look changes, so earlier copies are not reused.
    static let styleVersion = 3

    /// Names a layout, so a copy drawn for one screen is not reused on another.
    public static func cacheTag(screenSize: CGSize?) -> String {
        guard let screenSize else { return "v\(styleVersion)" }
        return "v\(styleVersion)-\(Int(screenSize.width.rounded()))x\(Int(screenSize.height.rounded()))"
    }

    /// Returns a JPEG copy of `imageData` with `text` in the bottom-right corner of the part
    /// macOS shows when the photo fills a screen of `screenSize` points (`nil`: no cropping).
    public static func render(imageData: Data, text: String, screenSize: CGSize?) throws -> Data {
        guard let source = CGImageSourceCreateWithData(imageData as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else { throw CaptionError.unreadableImage }

        let size = CGSize(width: image.width, height: image.height)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                  data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
                  space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
              )
        else { throw CaptionError.renderingFailed }

        context.draw(image, in: CGRect(origin: .zero, size: size))
        drawCaption(text, in: context, imageSize: size, screenSize: screenSize)

        let output = NSMutableData()
        guard let captioned = context.makeImage(),
              let destination = CGImageDestinationCreateWithData(output as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil)
        else { throw CaptionError.renderingFailed }
        CGImageDestinationAddImage(destination, captioned, [kCGImageDestinationLossyCompressionQuality: 0.92] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw CaptionError.renderingFailed }
        return output as Data
    }

    private static func drawCaption(_ text: String, in context: CGContext, imageSize: CGSize, screenSize: CGSize?) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        let screen = screenSize.flatMap { $0.width > 0 && $0.height > 0 ? $0 : nil }
            ?? CGSize(width: defaultScreenHeight * imageSize.width / imageSize.height, height: defaultScreenHeight)
        let visible = visibleRect(imageSize: imageSize, screenAspect: screen.width / screen.height)
        let pixelsPerPoint = visible.height / screen.height

        let font = CTFontCreateUIFontForLanguage(.system, fontSize * pixelsPerPoint, nil)
            ?? CTFontCreateWithName("Helvetica" as CFString, fontSize * pixelsPerPoint, nil)
        let line = line(text, font: font, maxWidth: visible.width * 0.5)

        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        var leading: CGFloat = 0
        let width = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))

        context.saveGState()
        context.textMatrix = .identity
        context.setShadow(
            offset: CGSize(width: 0, height: -0.5 * pixelsPerPoint),
            blur: 2 * pixelsPerPoint,
            color: CGColor(gray: 0, alpha: 0.85)
        )
        context.textPosition = CGPoint(
            x: visible.maxX - rightMargin * pixelsPerPoint - width,
            y: visible.minY + bottomMargin * pixelsPerPoint + descent
        )
        CTLineDraw(line, context)
        context.restoreGState()
    }

    /// The part of the photo macOS shows when it fills a screen of this shape, centred.
    private static func visibleRect(imageSize: CGSize, screenAspect: CGFloat) -> CGRect {
        let imageAspect = imageSize.width / imageSize.height
        if imageAspect > screenAspect {
            let width = imageSize.height * screenAspect
            return CGRect(x: (imageSize.width - width) / 2, y: 0, width: width, height: imageSize.height)
        } else {
            let height = imageSize.width / screenAspect
            return CGRect(x: 0, y: (imageSize.height - height) / 2, width: imageSize.width, height: height)
        }
    }

    /// One line of white text, cut with "…" when wider than `maxWidth`.
    private static func line(_ text: String, font: CTFont, maxWidth: CGFloat) -> CTLine {
        let attributes: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: 1, alpha: 0.95),
        ]
        let full = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
        guard CTLineGetTypographicBounds(full, nil, nil, nil) > Double(maxWidth) else { return full }
        let ellipsis = CTLineCreateWithAttributedString(NSAttributedString(string: "…", attributes: attributes))
        return CTLineCreateTruncatedLine(full, Double(maxWidth), .end, ellipsis) ?? full
    }
}
