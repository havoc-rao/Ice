import CoreGraphics

/// Builds native input without posting it, so modifier and motion semantics
/// can be checked independently of MenuBarAgent and Accessibility permission.
enum MacOS27NativeDragEvents {
    struct Sequence {
        let moveToStart: CGEvent
        let commandDown: CGEvent
        let mouseDown: CGEvent
        let dragged: [CGEvent]
        let mouseUp: CGEvent
        let commandUp: CGEvent
    }

    static func make(source: CGEventSource, from start: CGPoint, to end: CGPoint) -> Sequence? {
        let delta = CGVector(dx: end.x - start.x, dy: end.y - start.y)
        let distance = abs(delta.dx)
        guard [start.x, start.y, end.x, end.y, delta.dx, delta.dy].allSatisfy(\.isFinite),
              abs(delta.dx) < CGFloat(Int64.max), abs(delta.dy) < CGFloat(Int64.max),
              start != end else { return nil }
        guard let commandDown = CGEvent(keyboardEventSource: source, virtualKey: 0x37, keyDown: true),
              let commandUp = CGEvent(keyboardEventSource: source, virtualKey: 0x37, keyDown: false) else { return nil }
        commandDown.type = .flagsChanged
        commandDown.flags = .maskCommand
        commandUp.type = .flagsChanged
        commandUp.flags = []

        func mouseEvent(_ type: CGEventType, at point: CGPoint) -> CGEvent? {
            guard let event = CGEvent(
                mouseEventSource: source,
                mouseType: type,
                mouseCursorPosition: point,
                mouseButton: .left
            ) else { return nil }
            event.flags = type == .mouseMoved ? .maskNonCoalesced : [.maskCommand, .maskNonCoalesced]
            event.setIntegerValueField(.mouseEventClickState, value: type == .mouseMoved ? 0 : 1)
            return event
        }

        guard let moveToStart = mouseEvent(.mouseMoved, at: start),
              let mouseDown = mouseEvent(.leftMouseDown, at: start),
              let mouseUp = mouseEvent(.leftMouseUp, at: end) else { return nil }
        let steps = Int(min(42, max(12, (distance / 6).rounded(.up))))
        var dragged = [CGEvent]()
        var previousOffset = CGPoint.zero
        for index in 1 ... steps {
            let progress = CGFloat(index) / CGFloat(steps)
            let point = CGPoint(
                x: start.x + (end.x - start.x) * progress,
                y: start.y + (end.y - start.y) * progress
            )
            let offset = CGPoint(x: (point.x - start.x).rounded(), y: (point.y - start.y).rounded())
            guard let event = mouseEvent(.leftMouseDragged, at: point) else { return nil }
            event.setIntegerValueField(.mouseEventDeltaX, value: Int64(offset.x - previousOffset.x))
            event.setIntegerValueField(.mouseEventDeltaY, value: Int64(offset.y - previousOffset.y))
            dragged.append(event)
            previousOffset = offset
        }
        return Sequence(
            moveToStart: moveToStart, commandDown: commandDown, mouseDown: mouseDown,
            dragged: dragged, mouseUp: mouseUp, commandUp: commandUp
        )
    }
}
