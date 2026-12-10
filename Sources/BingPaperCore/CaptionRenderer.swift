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

/// Draws an image's title and description into its bottom-right corner,
/// white with a soft shadow so it reads on light and dark photos.
public enum CaptionRenderer {
    /// Returns a JPEG copy of `imageData` with the caption drawn on it.
    public static func render(imageData: Data, title: String, detail: String?) throws -> Data {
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
        drawCaption(title: title, detail: detail, in: context, size: size)

        let output = NSMutableData()
        guard let captioned = context.makeImage(),
              let destination = CGImageDestinationCreateWithData(output as CFMutableData, UTType.jpeg.identifier as CFString, 1, nil)
        else { throw CaptionError.renderingFailed }
        CGImageDestinationAddImage(destination, captioned, [kCGImageDestinationLossyCompressionQuality: 0.92] as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw CaptionError.renderingFailed }
        return output as Data
    }

    private static func drawCaption(title: String, detail: String?, in context: CGContext, size: CGSize) {
        // Sizes follow the photo, so the caption looks the same on any resolution.
        let titleSize = size.height * 0.022
        let detailSize = size.height * 0.016
        // macOS crops a 16:9 photo at the sides on 16:10 screens; keep clear of that.
        let rightMargin = size.width * 0.07
        let bottomMargin = size.height * 0.07
        let maxWidth = size.width * 0.45

        var lines: [CTLine] = [] // top to bottom
        if !title.isEmpty {
            lines.append(line(title, font: font(.emphasizedSystem, titleSize), maxWidth: maxWidth))
        }
        if let detail, !detail.isEmpty, detail != title {
            lines.append(line(detail, font: font(.system, detailSize), maxWidth: maxWidth))
        }
        guard !lines.isEmpty else { return }

        context.saveGState()
        context.textMatrix = .identity
        context.setShadow(
            offset: CGSize(width: 0, height: -titleSize * 0.06),
            blur: titleSize * 0.4,
            color: CGColor(gray: 0, alpha: 0.8)
        )
        var baseline = bottomMargin
        for line in lines.reversed() {
            var ascent: CGFloat = 0
            var descent: CGFloat = 0
            var leading: CGFloat = 0
            let width = CGFloat(CTLineGetTypographicBounds(line, &ascent, &descent, &leading))
            baseline += descent
            context.textPosition = CGPoint(x: size.width - rightMargin - width, y: baseline)
            CTLineDraw(line, context)
            baseline += ascent + leading + detailSize * 0.3
        }
        context.restoreGState()
    }

    private static func font(_ type: CTFontUIFontType, _ size: CGFloat) -> CTFont {
        CTFontCreateUIFontForLanguage(type, size, nil) ?? CTFontCreateWithName("Helvetica" as CFString, size, nil)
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
