import AppKit
import BingPaperCore
import SwiftUI

struct SettingsView: View {
    let model: AppModel
    @State private var launchAtLogin = LaunchAtLogin.isEnabled
    @State private var loginItemNote = LaunchAtLogin.note

    var body: some View {
        Form {
            Picker("Bing region", selection: marketBinding) {
                ForEach(BingMarket.all) { market in
                    Text(market.name).tag(market)
                }
            }

            Toggle("Set each new image as wallpaper", isOn: autoChangeBinding)

            Toggle("Show title and description on the wallpaper", isOn: captionBinding)

            Toggle("Launch at login", isOn: $launchAtLogin)
                .onChange(of: launchAtLogin) { _, enabled in
                    updateLaunchAtLogin(enabled)
                }
            if let loginItemNote {
                Text(loginItemNote)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            LabeledContent("Image folder") {
                HStack {
                    Text(model.storageDirectory.path(percentEncoded: false))
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .help(model.storageDirectory.path(percentEncoded: false))
                    Button("Choose…", action: chooseFolder)
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var marketBinding: Binding<BingMarket> {
        Binding(
            get: { model.market },
            set: { market in Task { await model.selectMarket(market) } }
        )
    }

    private var autoChangeBinding: Binding<Bool> {
        Binding(
            get: { model.changesWallpaperAutomatically },
            set: { model.changesWallpaperAutomatically = $0 }
        )
    }

    private var captionBinding: Binding<Bool> {
        Binding(
            get: { model.showsCaption },
            set: { model.showsCaption = $0 }
        )
    }

    private func updateLaunchAtLogin(_ enabled: Bool) {
        guard enabled != LaunchAtLogin.isEnabled else { return }
        do {
            try LaunchAtLogin.set(enabled)
        } catch {
            loginItemNote = "Could not change it: \(error.localizedDescription)"
            launchAtLogin = LaunchAtLogin.isEnabled
            return
        }
        loginItemNote = LaunchAtLogin.note
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = model.storageDirectory
        panel.prompt = "Use This Folder"
        NSApp.activate()
        guard panel.runModal() == .OK, let url = panel.url else { return }
        Task { await model.selectStorageDirectory(url) }
    }
}
