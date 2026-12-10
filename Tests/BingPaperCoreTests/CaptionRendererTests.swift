import Foundation
import Testing
import BingPaperCore

@Suite("CaptionRenderer")
struct CaptionRendererTests {
    /// A dark 1600×900 photo: any light pixel on it comes from the caption.
    let photo = TestImage.solidJPEG(width: 1600, height: 900, level: 40)

    @Test("Given a 1600×900 photo and a caption, when CaptionRenderer.render draws it, then the result is a JPEG of the same size")
    func keepsSizeAndFormat() throws {
        let output = try CaptionRenderer.render(imageData: photo, title: "Lake Bled", detail: "Bled, Slovenia (© Someone)")

        #expect(output.prefix(2) == Data([0xFF, 0xD8]))
        let pixels = try #require(TestImage.decode(output))
        #expect(pixels.width == 1600)
        #expect(pixels.height == 900)
    }

    @Test("Given a dark photo and a caption, when CaptionRenderer.render draws it, then light text appears in the bottom-right corner and the top-left stays as it was")
    func drawsInBottomRightCorner() throws {
        let output = try CaptionRenderer.render(imageData: photo, title: "Lake Bled", detail: "Bled, Slovenia (© Someone)")

        let pixels = try #require(TestImage.decode(output))
        #expect(pixels.maxRed(x: 800..<1600, y: 660..<900) > 150)
        #expect(pixels.maxRed(x: 0..<800, y: 0..<450) < 60)
    }

    @Test("Given a very long caption, when CaptionRenderer.render draws it, then the text stays out of the left 40% of the photo")
    func longCaptionStaysOnTheRight() throws {
        let long = String(repeating: "A very long description of a faraway place ", count: 10)

        let output = try CaptionRenderer.render(imageData: photo, title: long, detail: long)

        let pixels = try #require(TestImage.decode(output))
        #expect(pixels.maxRed(x: 0..<640, y: 0..<900) < 60)
        #expect(pixels.maxRed(x: 800..<1600, y: 660..<900) > 150)
    }

    @Test("Given data that is not an image, when CaptionRenderer.render is called, then it throws")
    func notAnImageThrows() {
        #expect(throws: (any Error).self) {
            try CaptionRenderer.render(imageData: Data("not a photo".utf8), title: "Title", detail: nil)
        }
    }
}
