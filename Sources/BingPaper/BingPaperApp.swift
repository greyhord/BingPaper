import AppKit
import BingPaperCore
import SwiftUI

@main
struct BingPaperApp: App {
    @State private var model: AppModel
    private let refresher: RefreshLoop

    init() {
        let model = AppModel(
            settings: AppSettings(),
            fetcher: URLSessionFetcher(),
            wallpaperSetter: DesktopWallpaperSetter(),
            screenSize: DesktopWallpaperSetter.captionScreenSize
        )
        model.load()
        _model = State(initialValue: model)
        refresher = RefreshLoop(model: model)
        refresher.start()
    }

    var body: some Scene {
        MenuBarExtra {
            MenuContentView(model: model)
        } label: {
            MenuBarIcon()
                .accessibilityLabel("BingPaper")
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(model: model)
        }
    }
}

/// The original BingPaper "b" glyph as a template, so macOS tints it for light and dark menu bars.
/// Falls back to a system symbol when the app runs without its bundle (e.g. `swift run`).
struct MenuBarIcon: View {
    private static let glyph: NSImage? = {
        guard let image = NSImage(named: "StatusBarIcon") else { return nil }
        image.isTemplate = true
        return image
    }()

    var body: some View {
        if let glyph = Self.glyph {
            Image(nsImage: glyph)
        } else {
            Image(systemName: "photo.on.rectangle.angled")
        }
    }
}

/// Checks Bing every hour and right after the Mac wakes up.
@MainActor
final class RefreshLoop {
    private let model: AppModel
    private var task: Task<Void, Never>?
    private var wakeObserver: NSObjectProtocol?

    init(model: AppModel) {
        self.model = model
    }

    func start(every interval: Duration = .seconds(60 * 60)) {
        task = Task { [model] in
            while !Task.isCancelled {
                await model.refresh()
                try? await Task.sleep(for: interval)
            }
        }
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [model] _ in
            Task { @MainActor in await model.refresh() }
        }
    }
}
