import Foundation
import PlatformServices

public struct WindowsKeyModifiers: OptionSet, Hashable {
    public let rawValue: UInt32

    public init(rawValue: UInt32) {
        self.rawValue = rawValue
    }

    public static let shift = WindowsKeyModifiers(rawValue: 1 << 0)
    public static let control = WindowsKeyModifiers(rawValue: 1 << 1)
    public static let alt = WindowsKeyModifiers(rawValue: 1 << 2)
    public static let win = WindowsKeyModifiers(rawValue: 1 << 3)
    public static let extended = WindowsKeyModifiers(rawValue: 1 << 4)
    public static let numericPad = WindowsKeyModifiers(rawValue: 1 << 5)

    public var platformFlags: PlatformModifierFlags {
        var flags: PlatformModifierFlags = []
        if contains(.shift) { flags.insert(.shift) }
        if contains(.control) { flags.insert(.control) }
        if contains(.alt) { flags.insert(.option) }
        if contains(.win) { flags.insert(.command) }
        if contains(.numericPad) { flags.insert(.numericPad) }
        return flags
    }
}

public final class WindowsInputEvent: PlatformInputEvent {
    public let typeMask: UInt64
    public let kind: PlatformEventKind
    public let timestamp: TimeInterval
    public let hostWindow: PlatformWindow?
    public let clickCount: Int
    public let stage: Int
    public let isARepeat: Bool
    public let characters: String?
    public let charactersIgnoringModifiers: String?
    public let scrollingDeltaX: CGFloat
    public let scrollingDeltaY: CGFloat
    public let hasPreciseScrollingDeltas: Bool
    public let virtualKeyCode: UInt32
    public let isExtendedKey: Bool
    public let keyPress: UInt16?
    public let windowsModifiers: WindowsKeyModifiers
    public let location: CGPoint
    public let scrollPhase: PlatformScrollPhase
    public let momentumScrollPhase: PlatformScrollPhase
    public let deltaX: CGFloat
    public let deltaY: CGFloat

    public init(
        typeMask: UInt64? = nil,
        kind: PlatformEventKind = .other,
        timestamp: TimeInterval = ProcessInfo.processInfo.systemUptime,
        hostWindow: PlatformWindow? = nil,
        clickCount: Int = 0,
        stage: Int = 0,
        isARepeat: Bool = false,
        characters: String? = nil,
        charactersIgnoringModifiers: String? = nil,
        scrollingDeltaX: CGFloat = 0,
        scrollingDeltaY: CGFloat = 0,
        hasPreciseScrollingDeltas: Bool = false,
        virtualKeyCode: UInt32 = 0,
        isExtendedKey: Bool = false,
        keyPress: UInt16? = nil,
        windowsModifiers: WindowsKeyModifiers = [],
        location: CGPoint = .zero,
        scrollPhase: PlatformScrollPhase = .none,
        momentumScrollPhase: PlatformScrollPhase = .none,
        deltaX: CGFloat = 0,
        deltaY: CGFloat = 0
    ) {
        let extended = isExtendedKey || windowsModifiers.contains(.extended)
        self.typeMask = typeMask ?? WindowsInputEvent.mask(for: kind)
        self.kind = kind
        self.timestamp = timestamp.isFinite ? timestamp : 0
        self.hostWindow = hostWindow
        self.clickCount = max(0, clickCount)
        self.stage = max(0, stage)
        self.isARepeat = isARepeat
        self.characters = characters
        self.charactersIgnoringModifiers = charactersIgnoringModifiers
        self.scrollingDeltaX = scrollingDeltaX.isFinite ? scrollingDeltaX : 0
        self.scrollingDeltaY = scrollingDeltaY.isFinite ? scrollingDeltaY : 0
        self.hasPreciseScrollingDeltas = hasPreciseScrollingDeltas
        self.virtualKeyCode = virtualKeyCode
        self.isExtendedKey = extended
        self.keyPress = keyPress ?? WindowsInputEvent.macKeyCode(forVirtualKey: virtualKeyCode, isExtended: extended)
        self.windowsModifiers = windowsModifiers
        self.location = CGPoint(x: location.x.isFinite ? location.x : 0, y: location.y.isFinite ? location.y : 0)
        self.scrollPhase = scrollPhase
        self.momentumScrollPhase = momentumScrollPhase
        self.deltaX = deltaX.isFinite ? deltaX : 0
        self.deltaY = deltaY.isFinite ? deltaY : 0
    }

    public var modifiers: PlatformModifierFlags {
        windowsModifiers.platformFlags
    }

    public var locationInWindow: CGPoint {
        location
    }

    public static func macKeyCode(forVirtualKey virtualKey: UInt32, isExtended: Bool) -> UInt16? {
        switch virtualKey {
        case 0x08: return 0x33
        case 0x09: return 0x30
        case 0x0D: return isExtended ? 0x4C : 0x24
        case 0x1B: return 0x35
        case 0x20: return 0x31
        case 0x21: return 0x74
        case 0x22: return 0x79
        case 0x23: return 0x77
        case 0x24: return 0x73
        case 0x25: return 0x7B
        case 0x26: return 0x7E
        case 0x27: return 0x7C
        case 0x28: return 0x7D
        case 0x2E: return 0x75
        default: return nil
        }
    }

    public static func mask(for kind: PlatformEventKind) -> UInt64 {
        let type: UInt64
        switch kind {
        case .mouseDown: type = 1
        case .mouseUp: type = 2
        case .rightMouseDown: type = 3
        case .rightMouseUp: type = 4
        case .mouseMoved: type = 5
        case .mouseDragged: type = 6
        case .rightMouseDragged: type = 7
        case .mouseEntered: type = 8
        case .mouseExited: type = 9
        case .keyDown: type = 10
        case .keyUp: type = 11
        case .modifiersChanged: type = 12
        case .rotate: type = 18
        case .scroll: type = 22
        case .otherMouseDown: type = 25
        case .otherMouseUp: type = 26
        case .otherMouseDragged: type = 27
        case .magnify: type = 30
        case .swipe: type = 31
        case .pressure: type = 34
        case .other: return 0
        }
        return 1 << type
    }

    public func copy(
        typeMask: UInt64? = nil,
        kind: PlatformEventKind? = nil,
        timestamp: TimeInterval? = nil,
        hostWindow: PlatformWindow? = nil,
        clickCount: Int? = nil,
        stage: Int? = nil,
        isARepeat: Bool? = nil,
        characters: String? = nil,
        charactersIgnoringModifiers: String? = nil,
        scrollingDeltaX: CGFloat? = nil,
        scrollingDeltaY: CGFloat? = nil,
        hasPreciseScrollingDeltas: Bool? = nil,
        virtualKeyCode: UInt32? = nil,
        isExtendedKey: Bool? = nil,
        keyPress: UInt16? = nil,
        windowsModifiers: WindowsKeyModifiers? = nil,
        location: CGPoint? = nil,
        scrollPhase: PlatformScrollPhase? = nil,
        momentumScrollPhase: PlatformScrollPhase? = nil,
        deltaX: CGFloat? = nil,
        deltaY: CGFloat? = nil
    ) -> WindowsInputEvent {
        let nextKind = kind ?? self.kind
        let nextVirtualKey = virtualKeyCode ?? self.virtualKeyCode
        var nextModifiers = windowsModifiers ?? self.windowsModifiers
        let nextExtended: Bool
        if let isExtendedKey = isExtendedKey {
            nextExtended = isExtendedKey
            if isExtendedKey {
                nextModifiers.insert(.extended)
            } else {
                nextModifiers.remove(.extended)
            }
        } else if let windowsModifiers = windowsModifiers, windowsModifiers.contains(.extended) != self.windowsModifiers.contains(.extended) {
            nextExtended = windowsModifiers.contains(.extended)
        } else {
            nextExtended = self.isExtendedKey
        }
        let nextKeyPress = keyPress ?? (nextVirtualKey != self.virtualKeyCode || nextExtended != self.isExtendedKey ? nil : self.keyPress)
        return WindowsInputEvent(
            typeMask: typeMask ?? (kind != nil ? WindowsInputEvent.mask(for: nextKind) : self.typeMask),
            kind: nextKind,
            timestamp: timestamp ?? self.timestamp,
            hostWindow: hostWindow ?? self.hostWindow,
            clickCount: clickCount ?? self.clickCount,
            stage: stage ?? self.stage,
            isARepeat: isARepeat ?? self.isARepeat,
            characters: characters ?? self.characters,
            charactersIgnoringModifiers: charactersIgnoringModifiers ?? self.charactersIgnoringModifiers,
            scrollingDeltaX: scrollingDeltaX ?? self.scrollingDeltaX,
            scrollingDeltaY: scrollingDeltaY ?? self.scrollingDeltaY,
            hasPreciseScrollingDeltas: hasPreciseScrollingDeltas ?? self.hasPreciseScrollingDeltas,
            virtualKeyCode: nextVirtualKey,
            isExtendedKey: nextExtended,
            keyPress: nextKeyPress,
            windowsModifiers: nextModifiers,
            location: location ?? self.location,
            scrollPhase: scrollPhase ?? self.scrollPhase,
            momentumScrollPhase: momentumScrollPhase ?? self.momentumScrollPhase,
            deltaX: deltaX ?? self.deltaX,
            deltaY: deltaY ?? self.deltaY
        )
    }
}

public protocol WindowsInputHost: AnyObject {
    var currentEvent: WindowsInputEvent? { get }
    var mouseLocation: CGPoint { get }
    var pressedMouseButtons: Int { get }
    var keyboardLanguages: [String] { get }
    var keyboardLanguage: String? { get }
    var keyboardSelectionDidChange: Notification.Name { get }
    var idleTime: TimeInterval { get }
    func postEvent(_ event: WindowsInputEvent, atStart: Bool)
}

public final class WindowsInput: PlatformInput {
    private struct LocalMonitor {
        let mask: UInt64
        let handler: (PlatformInputEvent) -> PlatformInputEvent?
    }

    private struct GlobalMonitor {
        let mask: UInt64
        let handler: (PlatformInputEvent) -> Void
    }

    private let host: WindowsInputHost
    private let lock = NSLock()
    private var nextID: UInt64 = 1
    private var localMonitors: [UInt64: LocalMonitor] = [:]
    private var globalMonitors: [UInt64: GlobalMonitor] = [:]

    public init(host: WindowsInputHost) {
        self.host = host
    }

    public var keyboardLanguages: [String] {
        host.keyboardLanguages
    }

    public var keyboardLanguage: String? {
        host.keyboardLanguage
    }

    public var keyboardSelectionDidChange: Notification.Name {
        host.keyboardSelectionDidChange
    }

    public var idleTime: TimeInterval {
        let value = host.idleTime
        return value.isFinite ? max(0, value) : 0
    }

    public var currentEvent: PlatformInputEvent? {
        host.currentEvent
    }

    public func pointerEvent(_ kind: PlatformEventKind, at point: CGPoint, in window: PlatformWindow) -> PlatformInputEvent? {
        WindowsInputEvent(
            kind: kind,
            hostWindow: window,
            clickCount: 1,
            location: point
        )
    }

    public var mouseLocation: CGPoint {
        let point = host.mouseLocation
        return CGPoint(x: point.x.isFinite ? point.x : 0, y: point.y.isFinite ? point.y : 0)
    }

    public var pressedMouseButtons: Int {
        max(0, host.pressedMouseButtons)
    }

    public var localMonitorCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return localMonitors.count
    }

    public var globalMonitorCount: Int {
        lock.lock()
        defer { lock.unlock() }
        return globalMonitors.count
    }

    public func postEvent(_ event: PlatformInputEvent, atStart: Bool) {
        guard let event = event as? WindowsInputEvent else { return }
        host.postEvent(event, atStart: atStart)
    }

    public func monitorLocal(mask: UInt64, handler: @escaping (PlatformInputEvent) -> PlatformInputEvent?) -> PlatformObservation? {
        guard mask != 0 else { return nil }
        let id: UInt64
        lock.lock()
        id = allocateIDLocked()
        localMonitors[id] = LocalMonitor(mask: mask, handler: handler)
        lock.unlock()
        return PlatformBlockObservation { [weak self] in
            self?.removeLocal(id: id)
        }
    }

    public func monitorGlobal(mask: UInt64, handler: @escaping (PlatformInputEvent) -> Void) -> PlatformObservation? {
        guard mask != 0 else { return nil }
        let id: UInt64
        lock.lock()
        id = allocateIDLocked()
        globalMonitors[id] = GlobalMonitor(mask: mask, handler: handler)
        lock.unlock()
        return PlatformBlockObservation { [weak self] in
            self?.removeGlobal(id: id)
        }
    }

    public func dispatchLocal(_ event: WindowsInputEvent) -> WindowsInputEvent? {
        guard event.typeMask != 0 else { return event }
        let snapshot: [(PlatformInputEvent) -> PlatformInputEvent?]
        lock.lock()
        snapshot = localMonitors.keys.sorted().compactMap { id in
            guard let entry = localMonitors[id], (entry.mask & event.typeMask) != 0 else { return nil }
            return entry.handler
        }
        lock.unlock()

        var current: WindowsInputEvent? = event
        for handler in snapshot {
            guard let active = current else { return nil }
            guard let next = handler(active) else { return nil }
            guard let typed = next as? WindowsInputEvent else { return nil }
            current = typed
        }
        return current
    }

    public func dispatchGlobal(_ event: WindowsInputEvent) {
        guard event.typeMask != 0 else { return }
        let snapshot: [(PlatformInputEvent) -> Void]
        lock.lock()
        snapshot = globalMonitors.keys.sorted().compactMap { id in
            guard let entry = globalMonitors[id], (entry.mask & event.typeMask) != 0 else { return nil }
            return entry.handler
        }
        lock.unlock()
        for handler in snapshot {
            handler(event)
        }
    }

    private func allocateIDLocked() -> UInt64 {
        let id = nextID
        nextID &+= 1
        if nextID == 0 { nextID = 1 }
        return id
    }

    private func removeLocal(id: UInt64) {
        lock.lock()
        localMonitors.removeValue(forKey: id)
        lock.unlock()
    }

    private func removeGlobal(id: UInt64) {
        lock.lock()
        globalMonitors.removeValue(forKey: id)
        lock.unlock()
    }
}
