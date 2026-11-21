import CoreGraphics

@main
enum MacOS27HostedItemGeometryTests {
    static func main() {
        typealias Item = MacOS27HostedItemGeometry.Item<String>
        typealias Container = MacOS27HostedItemGeometry.Container
        var assertions = 0
        func check(_ condition: Bool, _ description: String) {
            precondition(condition, description)
            assertions += 1
            print("PASS: \(description)")
        }
        let visibleID = "Ice.ControlItem.Visible"
        let boundaryID = "Ice.NativeBoundary.hidden.v2"
        let alwaysID = "Ice.NativeBoundary.alwaysHidden.v2"
        let strip = CGRect(x: 0, y: 0, width: 1728, height: 40)
        let stale = CGRect(x: 979, y: 7, width: 17, height: 24)
        let boundary = CGRect(x: 958, y: 0, width: 17, height: 38)
        let ice = CGRect(x: 979, y: 0, width: 17, height: 38)
        let pair = [
            Item(key: boundaryID, owner: 10, identifier: boundaryID, bounds: stale, requiresIdentity: true),
            Item(key: visibleID, owner: 10, identifier: visibleID, bounds: stale, requiresIdentity: true),
        ]
        func resolve(_ items: [Item], _ containers: [Container]) -> [String: CGRect] {
            MacOS27HostedItemGeometry.resolve(items: items, containers: containers, menuBarFrames: [strip])
        }
        let identified = [
            Container(owner: 10, identifier: visibleID, frame: ice),
            Container(owner: 10, identifier: boundaryID, frame: boundary),
            Container(owner: 10, identifier: visibleID, frame: ice),
            Container(owner: 10, identifier: boundaryID, frame: boundary),
        ]
        let frames = resolve(pair, identified)
        check(frames[boundaryID] == boundary, "coincident stale owner frames resolve by boundary identity")
        check(frames[visibleID] == ice, "Ice button never takes its boundary's hosted frame")
        check(frames.count == 2, "duplicate hosted containers do not consume extra item positions")
        check(resolve(Array(pair.reversed()), Array(identified.reversed())) == frames,
              "AX enumeration order cannot swap the two controls")
        let identities = [visibleID, boundaryID, boundaryID, visibleID, alwaysID, alwaysID, "plugin", "plugin"]
        let indices = MacOS27HostedItemGeometry.uniqueControlIndices(identifiers: identities) {
            $0.hasPrefix("Ice.ControlItem.") || $0.hasPrefix("Ice.NativeBoundary.")
        }
        check(indices == [0, 1, 4, 6, 7], "all Ice boundaries are deduplicated while ordinary same-name items survive")
        check(resolve(pair, [Container(owner: 10, identifier: nil, frame: ice)]).isEmpty,
              "one unidentified container cannot serve both Ice controls")
        check(resolve(pair, [
            Container(owner: 10, identifier: nil, frame: boundary),
            Container(owner: 10, identifier: nil, frame: ice),
        ]).isEmpty, "stale tied control positions are not repaired by PID order")
        check(resolve(pair, [
            Container(owner: 10, identifier: boundaryID, frame: ice),
            Container(owner: 10, identifier: visibleID, frame: ice),
        ]).isEmpty, "different identified controls with one frame remain unsafe")
        let ambiguous = resolve(pair, identified + [Container(owner: 10, identifier: boundaryID, frame: ice)])
        check(ambiguous[boundaryID] == nil && ambiguous[visibleID] == ice,
              "conflicting boundary variants are rejected without losing a valid Ice button")
        check(resolve(pair, identified.map { Container(owner: 20, identifier: $0.identifier, frame: $0.frame) }).isEmpty,
              "matching identifiers in another process are never accepted")
        check(resolve(pair, [Container(owner: 10, identifier: boundaryID,
              frame: CGRect(x: 958, y: 1121, width: 17, height: 24))]).isEmpty,
              "concealed off-display containers cannot become drag targets")
        check(resolve(pair, [Container(owner: 10, identifier: boundaryID,
              frame: CGRect(x: CGFloat.nan, y: 0, width: 17, height: 24))]).isEmpty,
              "non-finite container geometry is rejected")
        check(resolve(pair, [Container(owner: 10, identifier: boundaryID,
              frame: CGRect(x: 958, y: 0, width: 0, height: 24))]).isEmpty,
              "zero-width transitional containers are rejected")
        let ordinary = Item(key: "plugin", owner: 20, identifier: "plugin", bounds: stale, requiresIdentity: false)
        check(resolve([ordinary], [Container(owner: 20, identifier: nil, frame: boundary)])["plugin"] == boundary,
              "an unambiguous single-item application keeps its geometry fallback")
        let secondaryStrip = CGRect(x: -1920, y: 100, width: 1920, height: 40)
        let secondaryIce = CGRect(x: -700, y: 100, width: 17, height: 38)
        let secondary = Container(owner: 10, identifier: visibleID, frame: secondaryIce)
        let multiDisplay = identified + [secondary]
        check(resolve(pair, multiDisplay)[visibleID] == ice,
              "another display's same-identity control does not make the active display ambiguous")
        check(MacOS27HostedItemGeometry.resolve(items: pair, containers: multiDisplay,
              menuBarFrames: [secondaryStrip])[visibleID] == secondaryIce,
              "display-scoped identity matching accepts a negative-origin secondary display")
        let duplicateItems = [
            Item(key: "plugin#0", owner: 20, identifier: "plugin", bounds: boundary, requiresIdentity: false),
            Item(key: "plugin#1", owner: 20, identifier: "plugin", bounds: ice, requiresIdentity: false),
        ]
        let duplicateFrames = resolve(duplicateItems, [
            Container(owner: 20, identifier: "plugin", frame: boundary),
            Container(owner: 20, identifier: "plugin", frame: ice),
        ])
        check(duplicateFrames["plugin#0"] == boundary && duplicateFrames["plugin#1"] == ice,
              "ordinary same-identifier instances retain unique live position matches")
        let loggedBoundaryHost = CGRect(x: 1027, y: 0, width: 17, height: 38)
        let loggedIceHost = CGRect(x: 1179, y: 0, width: 33, height: 38)
        let loggedDescendants = [
            Container(owner: 10, identifier: "SettingsWindow", frame: CGRect(x: 481, y: 306, width: 900, height: 625)),
            Container(owner: 10, identifier: visibleID, frame: CGRect(x: 1178, y: 7, width: 35, height: 24)),
            Container(owner: 10, identifier: boundaryID, frame: CGRect(x: 1034, y: 7, width: 3, height: 24)),
        ]
        let canonicalBoundary = MacOS27HostedItemGeometry.identifiedContainer(
            owner: 10, hostFrame: loggedBoundaryHost, descendants: loggedDescendants
        )
        let canonicalIce = MacOS27HostedItemGeometry.identifiedContainer(
            owner: 10, hostFrame: loggedIceHost, descendants: loggedDescendants
        )
        check(canonicalBoundary?.identifier == boundaryID && canonicalBoundary?.frame == loggedBoundaryHost,
              "whole-application AX subtree resolves only the control inside the boundary host")
        check(canonicalIce?.identifier == visibleID && canonicalIce?.frame == loggedIceHost,
              "35-point button content and 33-point host resolve to one canonical container")
        let directBoundary = MacOS27HostedItemGeometry.identifiedContainer(
            owner: 10, hostFrame: loggedBoundaryHost, descendants: [loggedDescendants[2]]
        )
        check(directBoundary?.frame == canonicalBoundary?.frame,
              "application and presentation variants produce identical boundary geometry")
        let loggedItems = [
            Item(key: boundaryID, owner: 10, identifier: boundaryID, bounds: loggedDescendants[2].frame, requiresIdentity: true),
            Item(key: visibleID, owner: 10, identifier: visibleID, bounds: loggedDescendants[1].frame, requiresIdentity: true),
        ]
        let canonicalFrames = resolve(loggedItems, [canonicalBoundary!, canonicalIce!, directBoundary!, canonicalIce!])
        check(canonicalFrames[boundaryID] == loggedBoundaryHost && canonicalFrames[visibleID] == loggedIceHost,
              "captured macOS 27.2.1 hierarchy no longer yields ambiguous or missing control frames")
        check(MacOS27HostedItemGeometry.identifiedContainer(
            owner: 10, hostFrame: loggedBoundaryHost, descendants: [loggedDescendants[1]]
        ) == nil, "an unrelated control in an application subtree cannot claim another host")
        check(MacOS27HostedItemGeometry.identifiedContainer(
            owner: 20, hostFrame: loggedBoundaryHost, descendants: loggedDescendants
        ) == nil, "host association cannot cross owner identities")
        check(MacOS27HostedItemGeometry.identifiedContainer(
            owner: 10, hostFrame: loggedBoundaryHost,
            descendants: [loggedDescendants[2], Container(owner: 10, identifier: visibleID, frame: loggedDescendants[2].frame)]
        ) == nil, "two different identities actually inside one host remain rejected")
        check(MacOS27HostedItemGeometry.identifiedContainer(
            owner: 10, hostFrame: loggedBoundaryHost, descendants: [loggedDescendants[0]]
        ) == nil, "settings windows cannot be interpreted as menu bar controls")
        let own = Item(key: visibleID, owner: 10, identifier: visibleID,
                       bounds: CGRect(x: 979, y: 7, width: 17, height: 24), requiresIdentity: true)
        check(resolve([own], [Container(owner: 10, identifier: nil, frame: ice)])[visibleID] == ice,
              "an unidentified live container with exact owner geometry remains usable")
        let liveBoundary = CGRect(x: boundary.minX, y: 7, width: boundary.width, height: 24)
        let liveIce = CGRect(x: ice.minX, y: 7, width: ice.width, height: 24)
        check(MacOS27NativeBoundary.side(of: liveBoundary, relativeTo: liveIce) == .left,
              "identity-resolved boundary satisfies native hiding's left-side check")
        check(MacOS27NativeBoundary.canDrag(from: liveBoundary, to: liveIce, on: strip),
              "the resolved pair supports safe boundary alignment")
        check(!MacOS27NativeBoundary.canDrag(from: stale, to: stale, on: strip),
              "the observed old coincident pair remains rejected")
        let order = pair.sorted { frames[$0.key]!.minX < frames[$1.key]!.minX }.map(\.key)
        check(MacOS27NativeBoundary.isImmediatelyBefore(boundaryID, visibleID, in: order),
              "duplicate-free resolved controls converge to the required native order")
        print("\(assertions) hosted-item geometry assertions passed")
    }
}
