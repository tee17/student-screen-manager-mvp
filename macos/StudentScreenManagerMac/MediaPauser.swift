import AppKit
import CoreGraphics

enum MediaPauser {
    static func pauseAll() {
        let keyCode: UInt16 = 16 // NX_KEYTYPE_PLAY
        let keyDown = NSEvent.otherEvent(
            with: NSEvent.EventType.systemDefined,
            location: NSPoint.zero,
            modifierFlags: [],
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            subtype: 8,
            data1: Int((keyCode << 16) | 0x0a00),
            data2: -1
        )
        let keyUp = NSEvent.otherEvent(
            with: NSEvent.EventType.systemDefined,
            location: NSPoint.zero,
            modifierFlags: [],
            timestamp: 0,
            windowNumber: 0,
            context: nil,
            subtype: 8,
            data1: Int((keyCode << 16) | 0x0b00),
            data2: -1
        )
        keyDown?.cgEvent?.post(tap: CGEventTapLocation.cghidEventTap)
        keyUp?.cgEvent?.post(tap: CGEventTapLocation.cghidEventTap)
    }
}
