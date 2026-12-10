import AppKit
import BingPaperCore
import SwiftUI

struct MenuContentView: View {
    let model: AppModel
    @Environment(\.openSettings) private var openSettings
    @State private var thumbnail: NSImage?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            preview
            caption
            dayNavigation
            actions
            if let error = model.lastError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Divider()
            footer
        }
        .padding(12)
        .frame(width: 340)
        .task(id: model.currentImageFileURL) {
            thumbnail = model.currentImageFileURL.flatMap { Thumbnail.load($0, maxPixelSize: 680) }
        }
    }

    private var preview: some View {
        ZStack {
            Rectangle().fill(.quaternary)
            if let thumbnail {
                Image(nsImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Image(systemName: "photo")
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(height: 178)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .contentShape(Rectangle())
        .onTapGesture {
            if let url = model.currentImageFileURL { NSWorkspace.shared.open(url) }
        }
        .help("Open the full image")
    }

    @ViewBuilder
    private var caption: some View {
        if let image = model.currentImage {
            VStack(alignment: .leading, spacing: 4) {
                Text(image.headline)
                    .font(.headline)
                    .lineLimit(2)
                if image.caption != image.headline {
                    Text(image.caption)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
                if let credit = image.credit {
                    Text(credit)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }
        } else {
            Text(model.isRefreshing ? "Downloading the image of the day…" : "No images yet.")
                .foregroundStyle(.secondary)
        }
    }

    private var dayNavigation: some View {
        HStack {
            Button { model.showPrevious() } label: { Image(systemName: "chevron.left") }
                .disabled(!model.canGoPrevious)
                .help("Previous day")
            Spacer()
            Text(model.currentDay?.isoString ?? "—")
                .monospacedDigit()
            Spacer()
            Button { model.showNext() } label: { Image(systemName: "chevron.right") }
                .disabled(!model.canGoNext)
                .help("Next day")
        }
    }

    private var actions: some View {
        HStack {
            Button("Today") { model.showLatest() }
                .disabled(model.latestDay == nil)
                .help("Show the newest image and set it as wallpaper")
            Button("Set as Wallpaper") { model.applyCurrent() }
                .disabled(model.currentDay == nil)
            Spacer()
            if model.isRefreshing {
                ProgressView().controlSize(.small)
            } else {
                Button { Task { await model.refresh() } } label: { Image(systemName: "arrow.clockwise") }
                    .help("Check Bing for new images")
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 14) {
            if let link = model.currentImage?.copyrightLink {
                Link(destination: link) { Image(systemName: "info.circle") }
                    .help("About this image on Bing")
            }
            Button { NSWorkspace.shared.open(model.storageDirectory) } label: { Image(systemName: "folder") }
                .help("Open the image folder")
            Spacer()
            Button {
                NSApp.activate()
                openSettings()
            } label: { Image(systemName: "gearshape") }
                .help("Settings")
            Button { NSApp.terminate(nil) } label: { Image(systemName: "power") }
                .help("Quit BingPaper")
        }
        .buttonStyle(.borderless)
    }
}
