import CoreGraphics

@main
enum IceBarBackgroundSampleStateTests {
    static func main() {
        var assertions = 0
        func check(_ condition: Bool, _ description: String) {
            precondition(condition, description)
            assertions += 1
            print("PASS: \(description)")
        }
        let context = IceBarBackgroundSampleState.Context(
            displayID: 1, frame: CGRect(x: 0, y: 0, width: 1728, height: 1117), scale: 2
        )
        var state = IceBarBackgroundSampleState()
        check(state.needsRefresh(for: context, at: 10), "the first presentation samples its background")
        state.recordAttempt(for: context, at: 10)
        check(!state.needsRefresh(for: context, at: 10.1), "a repeated open reuses the current screen sample")
        check(!state.needsRefresh(for: context, at: 14.99), "a missing capture also avoids repeated synchronous attempts")
        check(state.needsRefresh(for: context, at: 15), "the existing five-second refresh interval remains effective")
        let otherDisplay = IceBarBackgroundSampleState.Context(displayID: 2, frame: context.frame, scale: 2)
        check(state.needsRefresh(for: otherDisplay, at: 11), "another display cannot reuse the first display's pixels")
        let moved = IceBarBackgroundSampleState.Context(
            displayID: 1, frame: context.frame.offsetBy(dx: -1728, dy: 0), scale: 2
        )
        check(state.needsRefresh(for: moved, at: 11), "changed display origins invalidate background geometry")
        let resized = IceBarBackgroundSampleState.Context(
            displayID: 1, frame: CGRect(x: 0, y: 0, width: 1512, height: 982), scale: 2
        )
        check(state.needsRefresh(for: resized, at: 11), "changed resolution invalidates the sample")
        let scaled = IceBarBackgroundSampleState.Context(displayID: 1, frame: context.frame, scale: 1)
        check(state.needsRefresh(for: scaled, at: 11), "a backing-scale change requires new pixels")
        state.invalidate()
        check(state.needsRefresh(for: context, at: 11), "Space or theme notifications override the cache interval")
        state.recordAttempt(for: context, at: 12)
        check(!state.needsRefresh(for: context, at: 12.1), "a refreshed sample can be reused immediately")
        check(state.needsRefresh(for: context, at: 11), "a reversed clock cannot make a sample indefinitely fresh")
        check(state.needsRefresh(for: context, at: .nan), "an invalid sample age never grants reuse")
        state.recordAttempt(for: otherDisplay, at: 13)
        check(state.context == otherDisplay, "a new attempt replaces only the current sampling context")
        print("\(assertions) Ice Bar background-sample assertions passed")
    }
}
