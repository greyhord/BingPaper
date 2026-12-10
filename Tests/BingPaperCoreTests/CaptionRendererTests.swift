import CoreGraphics
import Foundation
import Testing
import BingPaperCore

@Suite("CaptionRenderer")
struct CaptionRendererTests {
    /// A dark 1600×900 photo: any light pixel on it comes from the caption.
    let photo = TestImage.solidJPEG(width: 1600, height: 900, level: 40)
    let text = "Fallow deer at dawn, Cheshire, England"
    /// A 16:9 screen on which this photo is 2.5 pixels per point, so the text is large enough to find.
    let wideScreen = CGSize(width: 640, height: 360)
    /// A 16:10 screen: macOS fills it by cropping 80 pixels off each side of the photo.
    let narrowScreen = CGSize(width: 576, height: 360)

    @Test("Given a 1600×900 photo and a caption, when CaptionRenderer.render draws it, then the result is a JPEG of the same size")
    func keepsSizeAndFormat() throws {
        let output = try CaptionRenderer.render(imageData: photo, text: text, screenSize: nil)

        #expect(output.prefix(2) == Data([0xFF, 0xD8]))
        let pixels = try #require(TestImage.decode(output))
        #expect(pixels.width == 1600)
        #expect(pixels.height == 900)
    }

    @Test("Given a dark photo for a 16:9 screen, when CaptionRenderer.render draws a caption, then light text appears only in the bottom-right corner")
    func drawsInBottomRightCorner() throws {
        let output = try CaptionRenderer.render(imageData: photo, text: text, screenSize: wideScreen)

        let pixels = try #require(TestImage.decode(output))
        #expect(pixels.maxRed(x: 1100..<1600, y: 780..<900) > 150)
        #expect(pixels.maxRed(x: 0..<800, y: 0..<900) < 60)
        #expect(pixels.maxRed(x: 0..<1600, y: 0..<700) < 60)
    }

    @Test("Given a 16:9 photo for a 16:10 screen, when CaptionRenderer.render draws a caption, then the text ends inside the part macOS shows and the cropped right edge stays clean")
    func keepsClearOfCroppedEdge() throws {
        let output = try CaptionRenderer.render(imageData: photo, text: text, screenSize: narrowScreen)

        let pixels = try #require(TestImage.decode(output))
        #expect(pixels.maxRed(x: 1500..<1600, y: 0..<900) < 60)
        #expect(pixels.maxRed(x: 1000..<1450, y: 780..<900) > 150)
    }

    @Test("Given a very long caption, when CaptionRenderer.render draws it, then the text stays out of the left 40% of the photo")
    func longCaptionStaysOnTheRight() throws {
        let long = String(repeating: "A very long description of a faraway place ", count: 10)

        let output = try CaptionRenderer.render(imageData: photo, text: long, screenSize: wideScreen)

        let pixels = try #require(TestImage.decode(output))
        #expect(pixels.maxRed(x: 0..<640, y: 0..<900) < 60)
        #expect(pixels.maxRed(x: 1100..<1600, y: 780..<900) > 150)
    }

    @Test("Given two different screens, when CaptionRenderer.cacheTag names their layouts, then the names differ, and a screen-less layout has a name too")
    func cacheTagsDifferPerScreen() {
        #expect(CaptionRenderer.cacheTag(screenSize: wideScreen) != CaptionRenderer.cacheTag(screenSize: narrowScreen))
        #expect(!CaptionRenderer.cacheTag(screenSize: nil).isEmpty)
    }

    @Test("Given data that is not an image, when CaptionRenderer.render is called, then it throws")
    func notAnImageThrows() {
        #expect(throws: (any Error).self) {
            try CaptionRenderer.render(imageData: Data("not a photo".utf8), text: "Text", screenSize: nil)
        }
    }
}
