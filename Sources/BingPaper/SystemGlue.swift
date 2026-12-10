import AppKit
import BingPaperCore
import ImageIO
import ServiceManagement

/// Sets the image on every connected screen.
@MainActor
struct DesktopWallpaperSetter: WallpaperSetting {
    func setWallpaper(_ fileURL: URL) throws {
        for screen in NSScreen.screens {
            try NSWorkspace.shared.setDesktopImageURL(fileURL, for: screen, options: [:])
        }
    }
}

/// Registers BingPaper itself as a login item (System Settings → General → Login Items).
enum LaunchAtLogin {
    /// Registered, even if macOS still waits for the user's approval.
    static var isEnabled: Bool {
        let status = SMAppService.mainApp.status
        return status == .enabled || status == .requiresApproval
    }

    static func set(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }

    /// A hint when macOS needs the user to approve the login item.
    static var note: String? {
        SMAppService.mainApp.status == .requiresApproval
            ? "Approve BingPaper in System Settings → General → Login Items."
            : nil
    }
}

/// A small preview of a 4K image without decoding all of it.
enum Thumbnail {
    static func load(_ fileURL: URL, maxPixelSize: Int) -> NSImage? {
        guard let source = CGImageSourceCreateWithURL(fileURL as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return NSImage(cgImage: image, size: .zero)
    }
}
