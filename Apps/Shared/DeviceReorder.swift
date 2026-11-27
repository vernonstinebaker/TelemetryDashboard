import SwiftUI

extension Array where Element == DeviceReading {
    /// Apply SwiftUI's single-collection reorder difference to the card order.
    mutating func applyReorder(
        _ difference: ReorderDifference<DeviceReading.ID, ReorderableSingleCollectionIdentifier>
    ) {
        let moving = Set(difference.sources)
        guard moving.isEmpty == false else { return }

        var moved: [DeviceReading] = []
        moved.reserveCapacity(moving.count)
        removeAll { reading in
            guard moving.contains(reading.id) else { return false }
            moved.append(reading)
            return true
        }

        switch difference.destination.position {
        case let .before(id):
            if let index = firstIndex(where: { $0.id == id }) {
                insert(contentsOf: moved, at: index)
            } else {
                append(contentsOf: moved)
            }
        case .end:
            append(contentsOf: moved)
        }
    }
}
