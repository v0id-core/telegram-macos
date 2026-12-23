import Foundation
import PlatformServices
import PlatformWindows
import XCTest

final class WindowsInputTests: XCTestCase {
    private final class FakeWindow: PlatformWindow {
        var frame: CGRect = .zero
        var isKeyWindow = true
        var canBecomeKey = true
        var windowNumber = 1
        var backingScaleFactor: CGFloat = 1
        var visibleScreenFrame: CGRect?
        var contentHost: PlatformHost?
        var pointerLocation: CGPoint = .zero
        var isExposed = true
        func hasFocus(in host: PlatformHost) -> Bool { false }
        func orderFrontRegardless() {}
        func setCaptureExclusion(_ rect: CGRect?) -> Bool { false }
        func convertToScreen(_ rect: CGRect) -> CGRect { rect }
        func convertFromScreen(_ rect: CGRect) -> CGRect { rect }
        func host(at point: CGPoint) -> PlatformHost? { nil }
    }

    private final class Host: WindowsInputHost {
        var currentEvent: WindowsInputEvent?
        var mouseLocation: CGPoint = .zero
        var pressedMouseButtons = 0
        var keyboardLanguages: [String] = ["en-US", "ru-RU"]
        var keyboardLanguage: String? = "en-US"
        var keyboardSelectionDidChange = Notification.Name("WindowsKeyboardLayoutDidChange")
        var idleTime: TimeInterval = 0
        var posted: [(WindowsInputEvent, Bool)] = []

        func postEvent(_ event: WindowsInputEvent, atStart: Bool) {
            posted.append((event, atStart))
        }
    }

    func testMapsModifiersWithoutTurningExtendedIntoFunction() {
        let extendedKey = WindowsInputEvent(
            kind: .keyDown,
            virtualKeyCode: 0x0D,
            isExtendedKey: true,
            windowsModifiers: [.extended]
        )
        XCTAssertFalse(extendedKey.modifiers.contains(.function))
        XCTAssertEqual(extendedKey.keyPress, 0x4C)
        XCTAssertTrue(extendedKey.isReturn(withCommand: false))

        let plainReturn = WindowsInputEvent(
            kind: .keyDown,
            virtualKeyCode: 0x0D,
            windowsModifiers: []
        )
        XCTAssertEqual(plainReturn.keyPress, 0x24)
        XCTAssertTrue(plainReturn.isReturn(withCommand: false))

        let cmdKeypadEnter = WindowsInputEvent(
            kind: .keyDown,
            virtualKeyCode: 0x0D,
            windowsModifiers: [.extended, .win, .numericPad]
        )
        XCTAssertEqual(cmdKeypadEnter.modifiers, [.command, .numericPad])
        XCTAssertTrue(cmdKeypadEnter.isReturn(withCommand: true))

        let keypadOnly = WindowsInputEvent(
            kind: .keyDown,
            virtualKeyCode: 0x0D,
            windowsModifiers: [.extended, .numericPad]
        )
        XCTAssertTrue(keypadOnly.isReturn(withCommand: false))

        let shifted = WindowsInputEvent(
            kind: .keyDown,
            virtualKeyCode: 0x0D,
            windowsModifiers: [.shift, .control, .alt, .win]
        )
        XCTAssertEqual(shifted.modifiers, [.shift, .control, .option, .command])
        XCTAssertFalse(shifted.isReturn(withCommand: false))
    }

    func testNormalizesScrollPointerAndKeyboardState() {
        let host = Host()
        host.mouseLocation = CGPoint(x: 120, y: CGFloat.infinity)
        host.pressedMouseButtons = -3
        host.idleTime = -5
        let input = WindowsInput(host: host)

        XCTAssertEqual(input.mouseLocation, CGPoint(x: 120, y: 0))
        XCTAssertEqual(input.pressedMouseButtons, 0)
        XCTAssertEqual(input.idleTime, 0)
        XCTAssertEqual(input.keyboardLanguages, ["en-US", "ru-RU"])
        XCTAssertEqual(input.keyboardLanguage, "en-US")
        XCTAssertEqual(input.keyboardSelectionDidChange, host.keyboardSelectionDidChange)

        host.idleTime = .nan
        XCTAssertEqual(input.idleTime, 0)
        host.idleTime = 12.5
        XCTAssertEqual(input.idleTime, 12.5)
        host.pressedMouseButtons = 2
        XCTAssertEqual(input.pressedMouseButtons, 2)

        let scroll = WindowsInputEvent(
            kind: .scroll,
            timestamp: .infinity,
            clickCount: -1,
            stage: -2,
            isARepeat: true,
            characters: "a",
            charactersIgnoringModifiers: "A",
            scrollingDeltaX: CGFloat.nan,
            scrollingDeltaY: -120,
            hasPreciseScrollingDeltas: true,
            location: CGPoint(x: CGFloat.nan, y: 42),
            scrollPhase: .active,
            momentumScrollPhase: .ended,
            deltaX: 3,
            deltaY: CGFloat.infinity
        )
        XCTAssertEqual(scroll.timestamp, 0)
        XCTAssertEqual(scroll.clickCount, 0)
        XCTAssertEqual(scroll.stage, 0)
        XCTAssertTrue(scroll.isARepeat)
        XCTAssertEqual(scroll.characters, "a")
        XCTAssertEqual(scroll.charactersIgnoringModifiers, "A")
        XCTAssertEqual(scroll.scrollingDeltaX, 0)
        XCTAssertEqual(scroll.scrollingDeltaY, -120)
        XCTAssertTrue(scroll.hasPreciseScrollingDeltas)
        XCTAssertEqual(scroll.locationInWindow, CGPoint(x: 0, y: 42))
        XCTAssertEqual(scroll.scrollPhase, .active)
        XCTAssertEqual(scroll.momentumScrollPhase, .ended)
        XCTAssertEqual(scroll.deltaX, 3)
        XCTAssertEqual(scroll.deltaY, 0)
    }

    func testPointerEventAndPosting() {
        let host = Host()
        let input = WindowsInput(host: host)
        let window = FakeWindow()
        guard let pointer = input.pointerEvent(.mouseDown, at: CGPoint(x: 15, y: 25), in: window) as? WindowsInputEvent else {
            return XCTFail("Expected WindowsInputEvent")
        }
        XCTAssertEqual(pointer.kind, .mouseDown)
        XCTAssertEqual(pointer.clickCount, 1)
        XCTAssertTrue(pointer.hostWindow === window)
        XCTAssertEqual(pointer.locationInWindow, CGPoint(x: 15, y: 25))
        XCTAssertEqual(pointer.typeMask, WindowsInputEvent.mask(for: .mouseDown))

        let next = pointer.copy(kind: .mouseUp)
        input.postEvent(pointer, atStart: false)
        input.postEvent(next, atStart: true)
        XCTAssertEqual(host.posted.count, 2)
        XCTAssertFalse(host.posted[0].1)
        XCTAssertTrue(host.posted[1].1)
        XCTAssertEqual(host.posted[1].0.kind, .mouseUp)
        XCTAssertEqual(host.posted[1].0.typeMask, WindowsInputEvent.mask(for: .mouseUp))
    }

    func testLocalAndGlobalMonitorsFilterRewriteSwallowAndCancel() {
        let input = WindowsInput(host: Host())
        XCTAssertNil(input.monitorLocal(mask: 0) { $0 })
        XCTAssertNil(input.monitorGlobal(mask: 0) { _ in })

        let keyMask = WindowsInputEvent.mask(for: .keyDown)
        let scrollMask = WindowsInputEvent.mask(for: .scroll)
        let original = WindowsInputEvent(kind: .keyDown, virtualKeyCode: 0x0D)
        let rewritten = original.copy(characters: "ok")
        var order: [String] = []
        var globalCount = 0

        let first = input.monitorLocal(mask: keyMask) { _ in
            order.append("first")
            return rewritten
        }
        let second = input.monitorLocal(mask: keyMask) { event in
            order.append(event === rewritten ? "second-rewritten" : "second-original")
            return nil
        }
        let third = input.monitorLocal(mask: keyMask) { event in
            order.append("third")
            return event
        }
        let global = input.monitorGlobal(mask: scrollMask) { _ in
            globalCount += 1
        }

        XCTAssertNil(input.dispatchLocal(original))
        XCTAssertEqual(order, ["first", "second-rewritten"])

        second?.cancel()
        order.removeAll()
        let delivered = input.dispatchLocal(original)
        XCTAssertTrue(delivered === rewritten)
        XCTAssertEqual(order, ["first", "third"])

        input.dispatchGlobal(original)
        XCTAssertEqual(globalCount, 0)
        input.dispatchGlobal(WindowsInputEvent(kind: .scroll))
        XCTAssertEqual(globalCount, 1)

        first?.cancel()
        third?.cancel()
        global?.cancel()
        XCTAssertEqual(input.localMonitorCount, 0)
        XCTAssertEqual(input.globalMonitorCount, 0)
    }

    func testCopyRecalculatesKeyPressWhenKeyOrExtendedChanges() {
        let plain = WindowsInputEvent(kind: .keyDown, virtualKeyCode: 0x0D, isExtendedKey: false)
        XCTAssertEqual(plain.keyPress, 0x24)
        let extended = plain.copy(isExtendedKey: true)
        XCTAssertEqual(extended.keyPress, 0x4C)
        XCTAssertTrue(extended.windowsModifiers.contains(.extended))
        let backToPlain = extended.copy(isExtendedKey: false)
        XCTAssertEqual(backToPlain.keyPress, 0x24)
        XCTAssertFalse(backToPlain.windowsModifiers.contains(.extended))
        let viaModifier = plain.copy(windowsModifiers: [.extended])
        XCTAssertEqual(viaModifier.keyPress, 0x4C)
        let escape = plain.copy(virtualKeyCode: 0x1B)
        XCTAssertEqual(escape.keyPress, 0x35)
    }
}
