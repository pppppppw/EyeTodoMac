import AppKit
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

final class BreakOverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

@MainActor
final class BreakOverlayManager {
    static let shared = BreakOverlayManager()

    private var window: BreakOverlayWindow?
    private var observersInstalled = false

    private init() {}

    func show<Content: View>(fadeSeconds: Int, @ViewBuilder content: () -> Content) {
        guard let targetScreen = currentTargetScreen() else { return }
        close()
        installObserversIfNeeded()

        let window = BreakOverlayWindow(
            contentRect: targetScreen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: true
        )
        window.level = .screenSaver
        window.backgroundColor = .windowBackgroundColor
        window.isOpaque = true
        window.hasShadow = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        window.isMovable = false
        window.isReleasedWhenClosed = false
        window.animationBehavior = .none

        let controller = NSHostingController(rootView: content())
        controller.sizingOptions = []
        window.contentViewController = controller
        window.setFrame(targetScreen.frame, display: false)
        window.alphaValue = fadeSeconds > 0 ? 0 : 1
        self.window = window
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)

        if fadeSeconds > 0 {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = Double(fadeSeconds)
                window.animator().alphaValue = 1
            }
        }
    }

    func fadeOut(seconds: Int, completion: @escaping @MainActor () -> Void) {
        guard let window, seconds > 0 else {
            completion()
            return
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Double(seconds)
            window.animator().alphaValue = 0
        } completionHandler: { [weak self, weak window] in
            MainActor.assumeIsolated {
                guard let window, self?.window === window else { return }
                completion()
            }
        }
    }

    func close() {
        guard let window else { return }
        self.window = nil
        window.close()
        window.contentViewController = nil
    }

    private func installObserversIfNeeded() {
        guard !observersInstalled else { return }
        observersInstalled = true

        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshVisibleWindowFrame()
            }
        }

        NotificationCenter.default.addObserver(
            forName: NSWindow.didExitFullScreenNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshVisibleWindowFrame()
            }
        }

        NotificationCenter.default.addObserver(
            forName: NSWindow.didEnterFullScreenNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refreshVisibleWindowFrame()
            }
        }
    }

    private func refreshVisibleWindowFrame() {
        guard let window, window.isVisible else { return }
        let targetScreen = currentTargetScreen()
        guard let targetScreen else { return }
        if window.frame != targetScreen.frame {
            window.setFrame(targetScreen.frame, display: true)
        }
    }

    private func currentTargetScreen() -> NSScreen? {
        let mouseLocation = NSEvent.mouseLocation
        if let mouseScreen = NSScreen.screens.first(where: { NSMouseInRect(mouseLocation, $0.frame, false) }) {
            return mouseScreen
        }
        return NSApp.keyWindow?.screen ?? NSApp.mainWindow?.screen ?? NSScreen.main ?? NSScreen.screens.first
    }
}

@MainActor
final class OverlayBackgroundCache {
    private struct FileVersion: Equatable {
        let url: URL
        let modificationDate: Date?
        let byteCount: Int?
    }

    private let images = NSCache<NSURL, NSImage>()
    private var version: FileVersion?

    init() {
        images.countLimit = 1
    }

    func load(_ url: URL) async -> NSImage? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path) else {
            invalidate()
            return nil
        }
        let requested = FileVersion(
            url: url,
            modificationDate: attributes[.modificationDate] as? Date,
            byteCount: attributes[.size] as? Int
        )
        if version != requested {
            images.removeAllObjects()
            version = requested
        }
        if let image = images.object(forKey: url as NSURL) {
            return image
        }
        guard let image = await OverlayImageLoader.load(url, maxPixelSize: 2560),
              !Task.isCancelled, version == requested else { return nil }
        images.setObject(image, forKey: url as NSURL)
        return image
    }

    func invalidate() {
        version = nil
        images.removeAllObjects()
    }
}

enum OverlayImageLoader {
    @MainActor
    static func load(_ url: URL, maxPixelSize: Int) async -> NSImage? {
        let decode = Task.detached(priority: .utility) { () -> CGImage? in
            guard !Task.isCancelled,
                  let source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary)
            else { return nil }

            return CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
            ] as CFDictionary)
        }

        let image = await withTaskCancellationHandler {
            await decode.value
        } onCancel: {
            decode.cancel()
        }
        guard !Task.isCancelled else { return nil }
        if let image {
            return makeImage(from: NSBitmapImageRep(cgImage: image))
        }
        return renderSVG(url, maxPixelSize: maxPixelSize)
    }

    // AppKit supports SVG on macOS, while ImageIO does not decode it.
    @MainActor
    private static func renderSVG(_ url: URL, maxPixelSize: Int) -> NSImage? {
        guard UTType(filenameExtension: url.pathExtension)?.conforms(to: .svg) == true,
              let vector = NSImage(contentsOf: url),
              vector.size.width > 0, vector.size.height > 0
        else { return nil }

        let scale = CGFloat(maxPixelSize) / max(vector.size.width, vector.size.height)
        let width = max(1, Int((vector.size.width * scale).rounded()))
        let height = max(1, Int((vector.size.height * scale).rounded()))
        guard let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        ), let context = NSGraphicsContext(bitmapImageRep: bitmap) else { return nil }

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        vector.draw(in: NSRect(x: 0, y: 0, width: width, height: height))
        NSGraphicsContext.restoreGraphicsState()
        return makeImage(from: bitmap)
    }

    @MainActor
    private static func makeImage(from bitmap: NSBitmapImageRep) -> NSImage {
        let image = NSImage(size: bitmap.size)
        image.addRepresentation(bitmap)
        return image
    }
}

struct OverlayImagePreview: View {
    let url: URL
    @State private var image: NSImage?

    var body: some View {
        ZStack {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFit()
            }
        }
        .task(id: url) {
            image = nil
            let preview = await OverlayImageLoader.load(url, maxPixelSize: 320)
            guard !Task.isCancelled else { return }
            image = preview
        }
    }
}
