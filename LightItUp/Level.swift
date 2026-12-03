import SwiftUI

// MARK: - All seven game levels

enum Level: Int, CaseIterable {
    case L1 = 1
    case L2
    case L3
    case L4
    case L5
    case L6
    case L7

    var title: String {
        switch self {
        case .L1: return "STARTER"
        case .L2: return "QUICK REACTION"
        case .L3: return "FOCUS MODE"
        case .L4: return "DOUBLE LIGHT"
        case .L5: return "MEMORY FLASH"
        case .L6: return "DANGER ZONE"
        case .L7: return "BOSS RUSH"
        }
    }

    var description: String {
        switch self {
        case .L1:
            return "Tap the glowing cards."
        case .L2:
            return "React quickly and hit the targets."
        case .L3:
            return "Stay focused. Targets stay visible longer."
        case .L4:
            return "Find and hit two glowing cards."
        case .L5:
            return "Remember the sequence and repeat it."
        case .L6:
            return "Hit glowing targets. Avoid red traps."
        case .L7:
            return "Hit the moving boss three times."
        }
    }

    // Number of cards shown in each level.
    var cardCount: Int {
        switch self {
        case .L1: return 3
        case .L2: return 4
        case .L3: return 6
        case .L4: return 9
        case .L5: return 6
        case .L6: return 9
        case .L7: return 9
        }
    }

    // Number of columns in the card grid.
    var columnCount: Int {
        switch self {
        case .L1: return 3
        case .L2: return 2
        case .L3: return 3
        case .L4: return 3
        case .L5: return 3
        case .L6: return 3
        case .L7: return 3
        }
    }

    // Time a normal target remains visible.
    // Levels 3 and 4 are deliberately slower than before.
    var litWindow: Double {
        switch self {
        case .L1: return 1.8
        case .L2: return 1.6
        case .L3: return 2.2
        case .L4: return 2.0
        case .L5: return 0
        case .L6: return 2.0
        case .L7: return 2.2
        }
    }

    // Delay before another target appears.
    var spawnInterval: Double {
        switch self {
        case .L1: return 2.0
        case .L2: return 1.8
        case .L3: return 2.5
        case .L4: return 2.3
        case .L5: return 0
        case .L6: return 2.5
        case .L7: return 2.2
        }
    }

    // Number of normal targets that appear together.
    var targetCount: Int {
        switch self {
        case .L4: return 2
        case .L6: return 2
        default: return 1
        }
    }

    // Each level has its own visual colour.
    var glowColor: Color {
        switch self {
        case .L1: return .orange
        case .L2: return .cyan
        case .L3: return .purple
        case .L4: return .pink
        case .L5: return .yellow
        case .L6: return .red
        case .L7: return .mint
        }
    }

    // Time allocation weights.
    // Levels 3 and 4 receive 50% more time than the other levels.
    var timeWeight: Double {
        switch self {
        case .L3, .L4: return 1.5
        default: return 1.0
        }
    }
}
