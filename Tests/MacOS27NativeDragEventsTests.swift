import CoreGraphics

@main
enum MacOS27NativeDragEventsTests {
    static func main() {
        var assertions = 0
        func check(_ condition: Bool, _ description: String) {
            precondition(condition, description)
            assertions += 1
            print("PASS: \(description)")
        }
        guard let source = CGEventSource(stateID: .privateState) else {
            preconditionFailure("event source unavailable")
        }
        let start = CGPoint(x: 1106.5, y: 19)
        let end = CGPoint(x: 1177, y: 19)
        guard let events = MacOS27NativeDragEvents.make(source: source, from: start, to: end) else {
            preconditionFailure("event construction failed")
        }
        check(events.commandDown.type == .flagsChanged, "Command press is a modifier transition, not a typing event")
        check(events.commandUp.type == .flagsChanged, "Command release is a modifier transition")
        check(events.commandDown.flags == .maskCommand, "the modifier transition establishes Command")
        check(events.commandUp.flags.isEmpty, "the final modifier transition releases Command")
        check(events.commandDown.getIntegerValueField(.keyboardEventKeycode) == 0x37,
              "the transition names the left Command key")
        check(events.moveToStart.type == .mouseMoved && events.moveToStart.location == start,
              "the native host receives pointer entry before mouse-down")
        check(!events.moveToStart.flags.contains(.maskCommand), "pointer entry does not imply a held drag")
        check(events.mouseDown.type == .leftMouseDown && events.mouseDown.location == start,
              "mouse-down targets the observed boundary center")
        check(events.mouseUp.type == .leftMouseUp && events.mouseUp.location == end,
              "mouse-up targets the insertion point")
        let mouseEvents = [events.mouseDown] + events.dragged + [events.mouseUp]
        check(mouseEvents.allSatisfy { $0.flags.contains(.maskCommand) },
              "Command remains held through mouse-up")
        check(mouseEvents.allSatisfy { $0.flags.contains(.maskNonCoalesced) },
              "insertion samples are not coalesced")
        check(mouseEvents.allSatisfy { $0.getIntegerValueField(.mouseEventClickState) == 1 },
              "the drag retains one consistent click state")
        check(events.dragged.allSatisfy { $0.type == .leftMouseDragged }, "every motion sample is a held left drag")
        check(events.dragged.last?.location == end, "the final motion sample reaches the release point")
        check(events.dragged.reduce(0) { $0 + $1.getIntegerValueField(.mouseEventDeltaX) } == 71,
              "the observed fractional move carries a consistent nonzero horizontal delta")
        check(events.dragged.allSatisfy { $0.getIntegerValueField(.mouseEventDeltaY) == 0 },
              "a horizontal reorder does not invent vertical movement")
        let reverse = MacOS27NativeDragEvents.make(source: source, from: end, to: start)!
        check(reverse.dragged.reduce(0) { $0 + $1.getIntegerValueField(.mouseEventDeltaX) } == -71,
              "right-to-left reorder carries negative motion deltas")
        let diagonal = MacOS27NativeDragEvents.make(source: source, from: start, to: CGPoint(x: 1146.5, y: 21))!
        check(diagonal.dragged.reduce(0) { $0 + $1.getIntegerValueField(.mouseEventDeltaY) } == 2,
              "fractional samples preserve the full vertical displacement")
        let long = MacOS27NativeDragEvents.make(source: source, from: start, to: CGPoint(x: 2106.5, y: 19))!
        check(long.dragged.count == 42, "long native moves have a bounded sample count")
        check(long.dragged.reduce(0) { $0 + $1.getIntegerValueField(.mouseEventDeltaX) } == 1000,
              "bounded sampling does not lose displacement")
        check(MacOS27NativeDragEvents.make(source: source, from: start, to: start) == nil,
              "coincident geometry does not create input")
        check(MacOS27NativeDragEvents.make(source: source, from: CGPoint(x: CGFloat.nan, y: 19), to: end) == nil,
              "non-finite source geometry is rejected before event creation")
        check(MacOS27NativeDragEvents.make(source: source, from: start, to: CGPoint(x: CGFloat.infinity, y: 19)) == nil,
              "non-finite destination geometry is rejected before event creation")
        print("\(assertions) native-drag event assertions passed")
    }
}
