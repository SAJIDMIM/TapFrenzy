import SwiftUI

// MARK: - Card model
// Every card has an ID and a visual state.
// The game uses these states to show targets, traps and memory cards.

struct Card: Identifiable {
    let id: Int

    var isLit: Bool = false
    var isTrap: Bool = false
    var isHighlighted: Bool = false
    var isBoss: Bool = false
}
