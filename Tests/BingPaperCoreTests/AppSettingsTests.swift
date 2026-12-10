import Foundation
import Testing
import BingPaperCore

@Suite("AppSettings")
struct AppSettingsTests {
    let sandbox = Sandbox()

    @Test("Given empty preferences, when AppSettings is read, then the region is automatic, auto-change is on, the caption is off, images go to ~/Pictures/BingPaper and no day was shown yet")
    func defaults() {
        let home = URL(fileURLWithPath: "/Users/someone", isDirectory: true)
        let settings = AppSettings(defaults: sandbox.defaults, homeDirectory: home)

        #expect(settings.market == .automatic)
        #expect(settings.changesWallpaperAutomatically)
        #expect(!settings.showsCaption)
        #expect(settings.storageDirectory.path == "/Users/someone/Pictures/BingPaper")
        #expect(settings.lastShownDay == nil)
    }

    @Test("Given values written through one AppSettings, when another AppSettings reads the same preferences, then it sees the same values")
    func persistsValues() {
        let writer = AppSettings(defaults: sandbox.defaults)
        writer.market = .market(code: "ja-JP")
        writer.changesWallpaperAutomatically = false
        writer.showsCaption = true
        writer.storageDirectory = sandbox.subdirectory("Walls")
        writer.lastShownDay = Fixture.day("2026-12-10")

        let reader = AppSettings(defaults: sandbox.defaults)
        #expect(reader.market == .market(code: "ja-JP"))
        #expect(!reader.changesWallpaperAutomatically)
        #expect(reader.showsCaption)
        #expect(reader.storageDirectory.path == sandbox.subdirectory("Walls").path)
        #expect(reader.lastShownDay == Fixture.day("2026-12-10"))
    }
}
