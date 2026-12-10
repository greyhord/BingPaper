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
            wallpaperSetter: DesktopWallpaperSetter()
        )
        model.load()
        _model = State(initialValue: model)
        refresher = RefreshLoop(model: model)
        refresher.start()
    }

    var body: some Scene {
        MenuBarExtra("BingPaper", systemImage: "photo.on.rectangle.angled") {
            MenuContentView(model: model)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(model: model)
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
