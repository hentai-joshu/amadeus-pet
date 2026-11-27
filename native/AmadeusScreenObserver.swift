import AppKit
import Foundation
import ImageIO
import ScreenCaptureKit
import UniformTypeIdentifiers

let excludedBundleIds = Set([
    "com.amadeus.pet",
    "com.github.electron"
])
var captureInFlight = false

func emit(_ value: [String: Any]) {
    guard let data = try? JSONSerialization.data(withJSONObject: value),
          let line = String(data: data, encoding: .utf8),
          let output = (line + "\n").data(using: .utf8) else {
        return
    }
    FileHandle.standardOutput.write(output)
}

func isExcluded(_ application: SCRunningApplication?) -> Bool {
    guard let application else { return false }
    return excludedBundleIds.contains(application.bundleIdentifier.lowercased())
}

func finishCapture(_ image: CGImage?, error: Error?, scope: String, appName: String, bundleId: String) {
    defer { captureInFlight = false }
    if let error {
        emit(["type": "error", "message": error.localizedDescription])
        return
    }
    guard let image else {
        emit(["type": "error", "message": "未能获取屏幕图像。"])
        return
    }

    let data = NSMutableData()
    guard let destination = CGImageDestinationCreateWithData(
        data,
        UTType.png.identifier as CFString,
        1,
        nil
    ) else {
        emit(["type": "error", "message": "无法编码屏幕图像。"])
        return
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else {
        emit(["type": "error", "message": "无法完成屏幕图像编码。"])
        return
    }

    emit([
        "type": "screenshot",
        "scope": scope,
        "appName": appName,
        "bundleId": bundleId,
        "width": image.width,
        "height": image.height,
        "mimeType": "image/png",
        "data": data.base64EncodedString()
    ])
}

func matchingScreen(for point: NSPoint, displays: [SCDisplay]) -> SCDisplay? {
    guard let screen = NSScreen.screens.first(where: { $0.frame.contains(point) }),
          let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
        return displays.first
    }
    let displayId = CGDirectDisplayID(number.uint32Value)
    return displays.first(where: { $0.displayID == displayId }) ?? displays.first
}

func capture(scope: String, targetProcessID: pid_t? = nil) {
    guard !captureInFlight else {
        emit(["type": "error", "message": "已有屏幕观察请求正在进行。"])
        return
    }
    captureInFlight = true

    SCShareableContent.getExcludingDesktopWindows(false, onScreenWindowsOnly: true) { content, error in
        guard let content else {
            finishCapture(nil, error: error ?? NSError(domain: "AmadeusScreenObserver", code: 1, userInfo: [NSLocalizedDescriptionKey: "无法读取可捕获的屏幕内容。"]), scope: scope, appName: "", bundleId: "")
            return
        }

        let frontmost = NSWorkspace.shared.frontmostApplication
        let frontmostPid = frontmost?.processIdentifier
        let candidateWindows = content.windows.filter { window in
            window.isOnScreen &&
                window.frame.width > 1 &&
                window.frame.height > 1 &&
                !isExcluded(window.owningApplication)
        }
        let window = targetProcessID.flatMap { processID in
            candidateWindows.first(where: { $0.owningApplication?.processID == processID })
        } ?? candidateWindows.first(where: { window in
            guard let frontmostPid else { return false }
            return window.owningApplication?.processID == frontmostPid
        }) ?? candidateWindows.first

        let appName = window?.owningApplication?.applicationName ?? frontmost?.localizedName ?? ""
        let bundleId = window?.owningApplication?.bundleIdentifier ?? frontmost?.bundleIdentifier ?? ""
        let filter: SCContentFilter
        if scope == "window", let window {
            filter = SCContentFilter(desktopIndependentWindow: window)
        } else if let display = matchingScreen(for: NSEvent.mouseLocation, displays: content.displays) {
            let excludedApplications = content.applications.filter { isExcluded($0) }
            filter = SCContentFilter(display: display, excludingApplications: excludedApplications, exceptingWindows: [])
        } else {
            finishCapture(nil, error: NSError(domain: "AmadeusScreenObserver", code: 2, userInfo: [NSLocalizedDescriptionKey: "没有可捕获的显示器。"]), scope: scope, appName: appName, bundleId: bundleId)
            return
        }

        let configuration = SCStreamConfiguration()
        configuration.showsCursor = false
        configuration.capturesAudio = false
        configuration.includeChildWindows = true
        configuration.width = max(1, Int(filter.contentRect.width * CGFloat(filter.pointPixelScale)))
        configuration.height = max(1, Int(filter.contentRect.height * CGFloat(filter.pointPixelScale)))

        SCScreenshotManager.captureImage(contentFilter: filter, configuration: configuration) { image, captureError in
            finishCapture(image, error: captureError, scope: scope, appName: appName, bundleId: bundleId)
        }
    }
}

DispatchQueue.global(qos: .utility).async {
    while let line = readLine() {
        let parts = line.trimmingCharacters(in: .whitespacesAndNewlines)
            .split(separator: " ")
        let command = parts.first.map(String.init) ?? ""
        if command == "capture-window" || command == "capture-display" {
            let targetProcessID = parts.count > 1 ? Int32(parts[1]) : nil
            DispatchQueue.main.async {
                capture(
                    scope: command == "capture-window" ? "window" : "display",
                    targetProcessID: targetProcessID
                )
            }
        }
    }
}

NSApplication.shared.setActivationPolicy(.prohibited)
emit(["type": "ready"])
RunLoop.main.run()
