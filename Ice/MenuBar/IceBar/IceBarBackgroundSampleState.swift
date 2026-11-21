import CoreGraphics
import Foundation

struct IceBarBackgroundSampleState {
    struct Context: Equatable {
        let displayID: CGDirectDisplayID
        let frame: CGRect
        let scale: CGFloat
    }

    private(set) var context: Context?
    private var lastAttemptAt: TimeInterval?

    func needsRefresh(for requestedContext: Context, at time: TimeInterval) -> Bool {
        guard context == requestedContext, let lastAttemptAt else { return true }
        let age = time - lastAttemptAt
        return !age.isFinite || age < 0 || age >= 5
    }

    mutating func recordAttempt(for requestedContext: Context, at time: TimeInterval) {
        context = requestedContext
        lastAttemptAt = time
    }

    mutating func invalidate() {
        lastAttemptAt = nil
    }
}
