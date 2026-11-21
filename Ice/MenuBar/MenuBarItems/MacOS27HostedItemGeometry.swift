import CoreGraphics

/// Resolves hosted frames without assigning one app's controls by stale order.
enum MacOS27HostedItemGeometry {
    struct Item<Key: Hashable> {
        let key: Key
        let owner: Int32
        let identifier: String
        let bounds: CGRect
        let requiresIdentity: Bool
    }

    struct Container {
        let owner: Int32
        let identifier: String?
        let frame: CGRect
    }

    static func identifiedContainer(
        owner: Int32,
        hostFrame: CGRect,
        descendants: [Container]
    ) -> Container? {
        let hostGeometry = [hostFrame.minX, hostFrame.minY, hostFrame.width, hostFrame.height]
        guard hostGeometry.allSatisfy(\.isFinite), hostFrame.width > 0,
              hostFrame.height > 0, hostFrame.height <= 40 else { return nil }
        let candidates = descendants.filter { descendant in
            let frame = descendant.frame
            return descendant.owner == owner && descendant.identifier != nil &&
                [frame.minX, frame.minY, frame.width, frame.height].allSatisfy(\.isFinite) &&
                frame.width > 0 && frame.height > 0 && frame.height <= 40 &&
                hostFrame.contains(CGPoint(x: frame.midX, y: frame.midY)) &&
                abs(frame.midY - hostFrame.midY) <= 2
        }
        let identifiers = Set(candidates.compactMap(\.identifier))
        guard identifiers.count == 1, let identifier = identifiers.first else { return nil }
        return Container(owner: owner, identifier: identifier, frame: hostFrame)
    }

    static func uniqueControlIndices<Key: Hashable>(
        identifiers: [Key],
        isControl: (Key) -> Bool
    ) -> [Int] {
        var seen = Set<Key>()
        return identifiers.indices.filter { index in
            !isControl(identifiers[index]) || seen.insert(identifiers[index]).inserted
        }
    }

    static func resolve<Key: Hashable>(
        items: [Item<Key>],
        containers: [Container],
        menuBarFrames: [CGRect]
    ) -> [Key: CGRect] {
        func isUsable(_ frame: CGRect) -> Bool {
            [frame.minX, frame.minY, frame.width, frame.height].allSatisfy(\.isFinite) &&
                frame.width > 0 && frame.height > 0 &&
                menuBarFrames.contains { $0.contains(frame) }
        }
        func distinctFrames(_ candidates: [Container]) -> [CGRect] {
            candidates.reduce(into: []) { frames, candidate in
                if !frames.contains(candidate.frame) { frames.append(candidate.frame) }
            }
        }
        var resolved = [Key: CGRect]()
        let itemsByOwner = Dictionary(grouping: items, by: \.owner)
        let containersByOwner = Dictionary(grouping: containers.filter { isUsable($0.frame) }, by: \.owner)
        for (owner, ownerItems) in itemsByOwner {
            guard let ownerContainers = containersByOwner[owner] else { continue }
            for item in ownerItems {
                let identified = ownerContainers.filter { $0.identifier == item.identifier }
                let frames = distinctFrames(identified)
                let sameIdentityCount = ownerItems.filter { $0.identifier == item.identifier }.count
                if frames.count == 1, sameIdentityCount == 1 {
                    resolved[item.key] = frames[0]
                } else if !item.requiresIdentity, !identified.isEmpty, sameIdentityCount > 1 {
                    let matching = frames.filter {
                        abs($0.minX - item.bounds.minX) <= 1 &&
                            abs($0.maxX - item.bounds.maxX) <= 1 &&
                            abs($0.midY - item.bounds.midY) <= 2
                    }
                    if matching.count == 1 { resolved[item.key] = matching[0] }
                } else if identified.isEmpty {
                    let matching = distinctFrames(ownerContainers.filter {
                        $0.identifier == nil &&
                            abs($0.frame.minX - item.bounds.minX) <= 1 &&
                            abs($0.frame.maxX - item.bounds.maxX) <= 1 &&
                            abs($0.frame.midY - item.bounds.midY) <= 2
                    })
                    if matching.count == 1 { resolved[item.key] = matching[0] }
                }
            }
            // Unidentified multi-item controls must never be paired by PID/order.
            guard ownerItems.allSatisfy({ !$0.requiresIdentity }),
                  ownerContainers.allSatisfy({ $0.identifier == nil }) else { continue }
            let frames = distinctFrames(ownerContainers).sorted { $0.minX < $1.minX }
            let orderedItems = ownerItems.sorted { $0.bounds.minX < $1.bounds.minX }
            guard frames.count == orderedItems.count,
                  Set(frames.map(\.minX)).count == frames.count,
                  Set(orderedItems.map { $0.bounds.minX }).count == orderedItems.count else { continue }
            for (item, frame) in zip(orderedItems, frames) where resolved[item.key] == nil {
                guard !resolved.values.contains(frame) else { continue }
                resolved[item.key] = frame
            }
        }
        let collisions = Set(resolved.keys.filter { key in
            guard let frame = resolved[key] else { return false }
            return resolved.contains { $0.key != key && $0.value == frame }
        })
        for key in collisions { resolved[key] = nil }
        return resolved
    }
}
