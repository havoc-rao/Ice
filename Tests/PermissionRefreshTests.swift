import Cocoa
import Combine
import OSLog

@MainActor
enum AXHelpers {
    static var granted = false

    @discardableResult
    static func isProcessTrusted(prompt: Bool = false) -> Bool {
        granted
    }
}

@MainActor
enum ScreenCapture {
    static var granted = false

    static func cachedCheckPermissions(reset: Bool = false) -> Bool {
        granted
    }

    static func requestPermissions() {}
}

extension Logger {
    init(category: String) {
        self.init(subsystem: "PermissionRefreshTests", category: category)
    }
}

@main
@MainActor
struct PermissionRefreshTests {
    static func main() {
        var assertions = 0
        func check(_ condition: Bool, _ description: String) {
            precondition(condition, description)
            assertions += 1
            print("PASS: \(description)")
        }
        func drain(for seconds: TimeInterval = 0.05) {
            RunLoop.main.run(until: Date().addingTimeInterval(seconds))
        }

        var granted = false
        var requestCount = 0
        let permission = Permission(
            title: "Test", details: [], isRequired: false, settingsURL: nil,
            check: { granted }, request: { requestCount += 1 }
        )
        permission.stopCheck()
        check(!permission.hasPermission, "initial permission is denied")
        var updates = 0
        let observation = permission.$hasPermission.dropFirst().sink { _ in updates += 1 }
        permission.refresh()
        check(updates == 0, "unchanged permission does not publish another update")
        granted = true
        permission.refresh()
        check(permission.hasPermission, "explicit refresh recognizes external authorization")
        check(updates == 1, "authorization publishes exactly one state update")
        permission.refresh()
        check(updates == 1, "repeated successful checks do not publish duplicates")
        granted = false
        permission.refresh()
        check(!permission.hasPermission, "refresh recognizes revoked authorization")
        permission.performRequest()
        check(requestCount == 1, "request is performed once without a separate wait call")
        granted = true
        drain(for: 1.2)
        check(permission.hasPermission, "request restarts polling after setup stopped checks")
        permission.stopCheck()
        granted = false
        drain(for: 1.2)
        check(permission.hasPermission, "stopping checks still cancels periodic polling")
        observation.cancel()

        AXHelpers.granted = true
        ScreenCapture.granted = false
        let manager = AppPermissions()
        manager.stopAllChecks()
        drain()
        check(manager.permissionsState == .hasRequired, "startup can enter limited mode")
        ScreenCapture.granted = true
        check(!manager.screenRecording.hasPermission, "external authorization needs a refresh")
        NotificationCenter.default.post(name: NSApplication.didBecomeActiveNotification, object: nil)
        drain()
        check(manager.screenRecording.hasPermission, "returning to Ice refreshes screen recording after setup")
        check(manager.permissionsState == .hasAll, "manager publishes full authorization for settings UI")
        ScreenCapture.granted = false
        NotificationCenter.default.post(name: NSApplication.didBecomeActiveNotification, object: nil)
        drain()
        check(manager.permissionsState == .hasRequired, "activation also recognizes revoked screen recording")
        AXHelpers.granted = false
        NotificationCenter.default.post(name: NSApplication.didBecomeActiveNotification, object: nil)
        drain()
        check(manager.permissionsState == .missing, "activation recognizes revoked required permission")
        manager.stopAllChecks()
        print("\(assertions) permission-refresh assertions passed")
    }
}
