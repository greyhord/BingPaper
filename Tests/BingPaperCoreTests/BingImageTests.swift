import Foundation
import Testing
import BingPaperCore

@Suite("BingImage")
struct BingImageTests {
    func image(title: String, copyright: String) -> BingImage {
        BingImage(
            day: Fixture.day("2026-12-10"),
            title: title,
            copyright: copyright,
            copyrightLink: nil,
            imageURL: Fixture.uhdURL("Deer"),
            fallbackImageURL: Fixture.standardURL("Deer")
        )
    }

    @Test("Given Bing's text 'Fallow deer at dawn, Cheshire, England (© Ben Hall/Nature Picture Library)', when BingImage.caption and credit are read, then the caption is the description alone and the credit is the © part")
    func splitsDescriptionAndCredit() {
        let deer = image(title: "Info", copyright: "Fallow deer at dawn, Cheshire, England (© Ben Hall/Nature Picture Library)")
        #expect(deer.caption == "Fallow deer at dawn, Cheshire, England")
        #expect(deer.credit == "© Ben Hall/Nature Picture Library")
    }

    @Test("Given a credit in full-width brackets, when BingImage.caption and credit are read, then the brackets and credit are split off too")
    func splitsFullWidthCredit() {
        let image = image(title: "", copyright: "西湖的日出，杭州（© Someone/Getty Images）")
        #expect(image.caption == "西湖的日出，杭州")
        #expect(image.credit == "© Someone/Getty Images")
    }

    @Test("Given Bing's text without a credit, when BingImage.caption and credit are read, then the caption is the whole text and there is no credit")
    func noCredit() {
        let image = image(title: "", copyright: "Moraine Lake, Banff National Park, Canada")
        #expect(image.caption == "Moraine Lake, Banff National Park, Canada")
        #expect(image.credit == nil)
    }

    @Test(
        "Given Bing's placeholder title, when BingImage.headline is read, then it is the caption",
        arguments: ["Info", "info", "", "Fallow deer at dawn, Cheshire, England (© Ben Hall/Nature Picture Library)"]
    )
    func placeholderTitleUsesCaption(_ title: String) {
        let deer = image(title: title, copyright: "Fallow deer at dawn, Cheshire, England (© Ben Hall/Nature Picture Library)")
        #expect(deer.headline == "Fallow deer at dawn, Cheshire, England")
    }

    @Test("Given a real title, when BingImage.headline is read, then it is that title")
    func realTitleIsHeadline() {
        let deer = image(title: "Deer in the morning mist", copyright: "Fallow deer at dawn, Cheshire, England (© Ben Hall/Nature Picture Library)")
        #expect(deer.headline == "Deer in the morning mist")
    }
}
