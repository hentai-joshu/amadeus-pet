import AppKit
import ApplicationServices
import Foundation

let systemWideElement = AXUIElementCreateSystemWide()
var lastSelection = ""
var lastFrontmost = ""
var lastTrustedState: Bool?
var trustPromptChecked = false
var globalEventTap: CFMachPort?
var globalEventSource: CFRunLoopSource?

func emit(_ value: [String: Any]) {
    guard let data = try? JSONSerialization.data(withJSONObject: value),
          let line = String(data: data, encoding: .utf8),
          let output = (line + "\n").data(using: .utf8) else {
        return
    }
    FileHandle.standardOutput.write(output)
}

func attribute(_ element: AXUIElement, _ name: String) -> AnyObject? {
    var value: CFTypeRef?
    let result = AXUIElementCopyAttributeValue(element, name as CFString, &value)
    guard result == .success, let value else {
        return nil
    }
    return value as AnyObject
}

func stringAttribute(_ element: AXUIElement, _ name: String) -> String? {
    attribute(element, name) as? String
}

func rangedSelectedText(from element: AXUIElement) -> String? {
    guard let rangeObject = attribute(element, kAXSelectedTextRangeAttribute as String),
          CFGetTypeID(rangeObject) == AXValueGetTypeID() else {
        return nil
    }
    let rangeValue = rangeObject as! AXValue

    var range = CFRange()
    guard AXValueGetType(rangeValue) == .cfRange,
          AXValueGetValue(rangeValue, .cfRange, &range),
          range.location >= 0,
          range.length > 0 else {
        return nil
    }

    if let parameter = AXValueCreate(.cfRange, &range) {
        var value: CFTypeRef?
        let result = AXUIElementCopyParameterizedAttributeValue(
            element,
            kAXStringForRangeParameterizedAttribute as CFString,
            parameter,
            &value
        )
        if result == .success, let text = value as? String, !text.isEmpty {
            return text
        }
    }

    guard let value = stringAttribute(element, kAXValueAttribute as String) else {
        return nil
    }
    let nsValue = value as NSString
    guard range.location + range.length <= nsValue.length else {
        return nil
    }
    return nsValue.substring(with: NSRange(location: range.location, length: range.length))
}

func markerSelectedText(from element: AXUIElement) -> String? {
    guard let markerRange = attribute(element, kAXSelectedTextMarkerRangeAttribute as String) else {
        return nil
    }

    var value: CFTypeRef?
    let result = AXUIElementCopyParameterizedAttributeValue(
        element,
        kAXStringForTextMarkerRangeParameterizedAttribute as CFString,
        markerRange as CFTypeRef,
        &value
    )
    guard result == .success else {
        return nil
    }
    return value as? String
}

func selectedText(from element: AXUIElement) -> String? {
    var current = element
    for _ in 0..<12 {
        if let text = stringAttribute(current, kAXSelectedTextAttribute as String), !text.isEmpty {
            return text
        }
        if let text = markerSelectedText(from: current), !text.isEmpty {
            return text
        }
        if let text = rangedSelectedText(from: current), !text.isEmpty {
            return text
        }
        guard let parentValue = attribute(current, kAXParentAttribute as String) else {
            break
        }
        current = parentValue as! AXUIElement
    }
    return nil
}

func focusedElement(for app: NSRunningApplication) -> AXUIElement? {
    var focusedValue: CFTypeRef?
    let appElement = AXUIElementCreateApplication(app.processIdentifier)
    let appResult = AXUIElementCopyAttributeValue(
        appElement,
        kAXFocusedUIElementAttribute as CFString,
        &focusedValue
    )
    if appResult == .success, let focusedValue {
        return (focusedValue as! AXUIElement)
    }

    focusedValue = nil
    let systemResult = AXUIElementCopyAttributeValue(
        systemWideElement,
        kAXFocusedUIElementAttribute as CFString,
        &focusedValue
    )
    guard systemResult == .success, let focusedValue else {
        return nil
    }
    return (focusedValue as! AXUIElement)
}

func emitFrontmost(_ app: NSRunningApplication) {
    let bundleId = app.bundleIdentifier ?? ""
    let name = app.localizedName ?? ""
    let fingerprint = "\(bundleId)|\(name)"
    guard fingerprint != lastFrontmost else {
        return
    }
    lastFrontmost = fingerprint
    emit([
        "type": "frontmost",
        "appName": app.localizedName ?? "",
        "bundleId": bundleId,
        "processId": app.processIdentifier
    ])
}

func isTrusted(prompt: Bool = false) -> Bool {
    if prompt {
        // 用户主动使用划词时才弹系统授权框，把当前二进制加入辅助功能列表
        trustPromptChecked = true
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }
    if !trustPromptChecked {
        trustPromptChecked = true
        // 启动时只查询状态，不打断用户
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: false] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }
    return AXIsProcessTrusted()
}

func isAmadeus(_ app: NSRunningApplication) -> Bool {
    let name = (app.localizedName ?? "").lowercased()
    let bundleId = (app.bundleIdentifier ?? "").lowercased()
    return name == "amadeus pet" ||
        bundleId == "com.amadeus.pet" || bundleId == "com.github.electron"
}

func isWeChat(_ app: NSRunningApplication) -> Bool {
    let name = (app.localizedName ?? "").lowercased()
    let bundleId = (app.bundleIdentifier ?? "").lowercased()
    return name == "微信" || name == "wechat" || bundleId == "com.tencent.xinwechat"
}

func snapshotPasteboard() -> [[String: Data]] {
    let pasteboard = NSPasteboard.general
    return (pasteboard.pasteboardItems ?? []).map { item in
        var values: [String: Data] = [:]
        for type in item.types {
            if let data = item.data(forType: type) {
                values[type.rawValue] = data
            }
        }
        return values
    }.filter { !$0.isEmpty }
}

func restorePasteboard(_ snapshot: [[String: Data]]) {
    let pasteboard = NSPasteboard.general
    pasteboard.clearContents()
    let items = snapshot.map { values -> NSPasteboardItem in
        let item = NSPasteboardItem()
        for (rawType, data) in values {
            item.setData(data, forType: NSPasteboard.PasteboardType(rawValue: rawType))
        }
        return item
    }
    if !items.isEmpty {
        _ = pasteboard.writeObjects(items)
    }
}

func sendCommandC() {
    let source = CGEventSource(stateID: .combinedSessionState)
    let keyDown = CGEvent(keyboardEventSource: source, virtualKey: 8, keyDown: true)
    let keyUp = CGEvent(keyboardEventSource: source, virtualKey: 8, keyDown: false)
    keyDown?.flags = .maskCommand
    keyUp?.flags = .maskCommand
    keyDown?.post(tap: .cghidEventTap)
    keyUp?.post(tap: .cghidEventTap)
}

func captureWeChatSelection() {
    guard lastSelection.isEmpty,
          let app = NSWorkspace.shared.frontmostApplication,
          isWeChat(app) else {
        return
    }

    let pasteboard = NSPasteboard.general
    let originalChangeCount = pasteboard.changeCount
    let originalString = pasteboard.string(forType: .string)
    let snapshot = snapshotPasteboard()
    sendCommandC()

    var text: String?
    for _ in 0..<20 {
        Thread.sleep(forTimeInterval: 0.1)
        let currentString = pasteboard.string(forType: .string)
        if pasteboard.changeCount != originalChangeCount || currentString != originalString {
            text = currentString
            break
        }
    }
    restorePasteboard(snapshot)

    let trimmed = (text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    guard trimmed.count >= 2, trimmed.count <= 5000 else {
        return
    }

    let bundleId = app.bundleIdentifier ?? ""
    let fingerprint = "\(bundleId)|\(trimmed)"
    guard fingerprint != lastSelection else {
        return
    }
    lastSelection = fingerprint
    emit([
        "type": "selection",
        "text": trimmed,
        "appName": app.localizedName ?? "",
        "bundleId": bundleId
    ])
}

func clearSelection() {
    if !lastSelection.isEmpty {
        lastSelection = ""
        emit(["type": "selection-cleared"])
    }
}

func pollSelection() {
    let trusted = isTrusted()
    if trusted != lastTrustedState {
        lastTrustedState = trusted
        emit(["type": "status", "accessibilityTrusted": trusted])
    }

    guard trusted,
          let frontmostApp = NSWorkspace.shared.frontmostApplication else {
        clearSelection()
        lastFrontmost = ""
        return
    }
    emitFrontmost(frontmostApp)
    if isAmadeus(frontmostApp) {
        return
    }

    guard let focusedElement = focusedElement(for: frontmostApp) else {
        clearSelection()
        return
    }

    let role = stringAttribute(focusedElement, kAXRoleAttribute as String) ?? ""
    if role.lowercased().contains("secure") {
        clearSelection()
        return
    }

    let text = (selectedText(from: focusedElement) ?? "")
        .trimmingCharacters(in: .whitespacesAndNewlines)
    guard text.count >= 2, text.count <= 5000 else {
        clearSelection()
        return
    }

    let bundleId = frontmostApp.bundleIdentifier ?? ""
    let fingerprint = "\(bundleId)|\(text)"
    guard fingerprint != lastSelection else {
        return
    }
    lastSelection = fingerprint

    emit([
        "type": "selection",
        "text": text,
        "appName": frontmostApp.localizedName ?? "",
        "bundleId": bundleId
    ])
}

DispatchQueue.global(qos: .utility).async {
    while let line = readLine() {
        let command = line.trimmingCharacters(in: .whitespacesAndNewlines)
        if command == "capture" {
            DispatchQueue.main.async {
                lastSelection = ""
                pollSelection()
                captureWeChatSelection()
            }
        } else if command == "prompt" {
            DispatchQueue.main.async {
                let trusted = isTrusted(prompt: true)
                lastTrustedState = trusted
                emit(["type": "status", "accessibilityTrusted": trusted])
            }
        }
    }
}

NSApplication.shared.setActivationPolicy(.prohibited)
emit(["type": "status", "accessibilityTrusted": isTrusted()])
let mouseEventMask = (CGEventMask(1) << CGEventType.leftMouseDown.rawValue) |
    (CGEventMask(1) << CGEventType.rightMouseDown.rawValue)
let shortcutEventMask = (CGEventMask(1) << CGEventType.keyDown.rawValue)
globalEventTap = CGEvent.tapCreate(
    tap: .cgSessionEventTap,
    place: .headInsertEventTap,
    options: .listenOnly,
    eventsOfInterest: mouseEventMask | shortcutEventMask,
    callback: { _, type, event, _ in
        if type == .leftMouseDown || type == .rightMouseDown {
            emit(["type": "mouse-down"])
        } else if type == .keyDown &&
                    event.getIntegerValueField(.keyboardEventKeycode) == 16 &&
                    event.flags.contains(.maskCommand) &&
                    event.flags.contains(.maskAlternate) {
            emit(["type": "shortcut"])
        }
        return Unmanaged.passUnretained(event)
    },
    userInfo: nil
)
if let globalEventTap {
    globalEventSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, globalEventTap, 0)
    if let globalEventSource {
        CFRunLoopAddSource(CFRunLoopGetMain(), globalEventSource, .commonModes)
    }
    CGEvent.tapEnable(tap: globalEventTap, enable: true)
}
Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { _ in
    pollSelection()
}
RunLoop.main.run()
