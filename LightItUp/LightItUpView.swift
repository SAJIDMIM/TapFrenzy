import SwiftUI
import Combine
import UIKit

struct LightItUpView: View {

    // MARK: - Theme

    let isDarkMode: Bool

    private var backgroundColor: Color {
        isDarkMode
        ? Color(red: 0.025, green: 0.035, blue: 0.08)
        : Color(red: 0.94, green: 0.96, blue: 1.0)
    }

    private var mainTextColor: Color {
        isDarkMode ? .white : Color(red: 0.08, green: 0.10, blue: 0.18)
    }

    private var secondaryTextColor: Color {
        isDarkMode ? .white.opacity(0.65) : .black.opacity(0.55)
    }

    // MARK: - Saved settings

    @AppStorage("lightItUpRoundLength")
    private var roundLength = 60

    @AppStorage("lightItUpHighScore30")
    private var highScore30 = 0

    @AppStorage("lightItUpHighScore60")
    private var highScore60 = 0

    @AppStorage("lightItUpHighScore90")
    private var highScore90 = 0

    // MARK: - Game state

    @State private var cards: [Card] = []

    @State private var score = 0
    @State private var lives = 3
    @State private var elapsedTime: Double = 0

    @State private var currentLevel: Level = .L1

    @State private var isPlaying = false
    @State private var gameOver = false
    @State private var showSettings = false

    @State private var correctTaps = 0
    @State private var wrongTaps = 0

    // MARK: - Normal target state

    @State private var activeTargets: Set<Int> = []
    @State private var targetTimers: [Int: Double] = [:]
    @State private var nextSpawnTime: Double = 0

    // MARK: - Level 5: Memory Flash

    @State private var memorySequence: [Int] = []
    @State private var memoryInputIndex = 0
    @State private var memoryPlaybackIndex = 0
    @State private var memoryClock: Double = 0
    @State private var isMemoryPlayback = false
    @State private var isMemoryInput = false

    // MARK: - Level 6: Danger Zone

    @State private var trapCards: Set<Int> = []

    // MARK: - Level 7: Boss Rush

    @State private var bossCardID: Int?
    @State private var bossHits = 0
    @State private var bossTimer: Double = 0

    // MARK: - Level transition

    @State private var isIntermission = false
    @State private var intermissionRemaining: Double = 5
    @State private var pendingLevel: Level?

    @State private var animateGlow = false

    // MARK: - Game timer

    private let gameTimer = Timer.publish(
        every: 0.05,
        on: .main,
        in: .common
    ).autoconnect()

    // MARK: - High score

    private var currentHighScore: Int {
        switch roundLength {
        case 30: return highScore30
        case 60: return highScore60
        default: return highScore90
        }
    }

    // MARK: - Level time allocation

    private var totalTimeWeight: Double {
        Level.allCases.reduce(0) { $0 + $1.timeWeight }
    }

    // Calculates when the current level should finish.
    // Levels 3 and 4 receive a longer playing period.
    private func levelEndTime(_ level: Level) -> Double {
        let completedWeight = Level.allCases
            .filter { $0.rawValue <= level.rawValue }
            .reduce(0) { $0 + $1.timeWeight }

        return Double(roundLength) * completedWeight / totalTimeWeight
    }

    // MARK: - Main screen

    var body: some View {
        ZStack {
            backgroundColor
                .ignoresSafeArea()

            // Animated background glow.
            Circle()
                .fill(currentLevel.glowColor.opacity(0.12))
                .frame(width: 280, height: 280)
                .blur(radius: 90)
                .offset(x: animateGlow ? 130 : -130, y: -250)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {

                    header

                    scorePanel

                    timerPanel

                    if isIntermission {
                        intermissionPanel
                    } else if gameOver {
                        resultPanel
                    } else if isPlaying {
                        levelInformation

                        gameBoard

                        instructionText
                    } else {
                        startPanel
                    }

                    Spacer(minLength: 20)
                }
                .padding(.horizontal, 18)
                .padding(.top, 15)
                .padding(.bottom, 30)
            }
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
        .onReceive(gameTimer) { _ in
            updateGame()
        }
        .onAppear {
            animateGlow = true
        }
        .sheet(isPresented: $showSettings) {
            settingsSheet
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("LIGHT IT UP")
                    .font(.system(size: 27, weight: .black, design: .rounded))
                    .foregroundStyle(mainTextColor)

                Text("7 LEVEL NEON CHALLENGE")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(2)
                    .foregroundStyle(secondaryTextColor)
            }

            Spacer()

            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(mainTextColor)
                    .frame(width: 46, height: 46)
                    .background(.ultraThinMaterial, in: Circle())
                    .overlay {
                        Circle()
                            .stroke(.white.opacity(0.15), lineWidth: 1)
                    }
            }
            .disabled(isPlaying)
            .opacity(isPlaying ? 0.4 : 1)
        }
    }

    // MARK: - Glass panel style

    private func glassPanel<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {
        content()
            .padding(16)
            .background {
                RoundedRectangle(cornerRadius: 22)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: 22)
                            .stroke(
                                .white.opacity(isDarkMode ? 0.16 : 0.5),
                                lineWidth: 1
                            )
                    }
            }
            .shadow(
                color: currentLevel.glowColor.opacity(0.12),
                radius: 16
            )
    }

    // MARK: - Score panel

    private var scorePanel: some View {
        glassPanel {
            HStack {
                statItem(
                    title: "SCORE",
                    value: "\(score)",
                    color: .cyan
                )

                Spacer()

                statItem(
                    title: "LEVEL",
                    value: "\(currentLevel.rawValue)/7",
                    color: currentLevel.glowColor
                )

                Spacer()

                VStack(spacing: 6) {
                    Text("LIVES")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(secondaryTextColor)

                    HStack(spacing: 3) {
                        ForEach(0..<3, id: \.self) { index in
                            Image(systemName: index < lives ? "heart.fill" : "heart")
                                .font(.system(size: 15))
                                .foregroundStyle(index < lives ? .red : .gray)
                        }
                    }
                }
            }
        }
    }

    private func statItem(
        title: String,
        value: String,
        color: Color
    ) -> some View {
        VStack(spacing: 5) {
            Text(title)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(secondaryTextColor)

            Text(value)
                .font(.system(size: 23, weight: .black, design: .rounded))
                .foregroundStyle(color)
                .contentTransition(.numericText())
        }
    }

    // MARK: - Timer panel

    private var timerPanel: some View {
        glassPanel {
            VStack(spacing: 9) {
                HStack {
                    Text("ROUND TIME")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(secondaryTextColor)

                    Spacer()

                    Text("\(max(0, roundLength - Int(elapsedTime)))s")
                        .font(.system(size: 18, weight: .black, design: .rounded))
                        .foregroundStyle(mainTextColor)
                        .monospacedDigit()
                }

                ProgressView(
                    value: min(elapsedTime / Double(roundLength), 1)
                )
                .tint(currentLevel.glowColor)
            }
        }
    }

    // MARK: - Start panel

    private var startPanel: some View {
        glassPanel {
            VStack(spacing: 16) {
                Image(systemName: "sparkles")
                    .font(.system(size: 42))
                    .foregroundStyle(.cyan)
                    .shadow(color: .cyan.opacity(0.7), radius: 15)

                Text("READY TO PLAY?")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(mainTextColor)

                Text("Complete all 7 levels, beat your high score and test your reaction skills.")
                    .font(.system(size: 13))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(secondaryTextColor)

                Text("ROUND: \(roundLength) SECONDS")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.cyan)

                Button {
                    startGame()
                } label: {
                    Text("START GAME")
                        .font(.system(size: 15, weight: .black))
                        .tracking(1)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(
                                colors: [.cyan, .blue, .purple],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            in: RoundedRectangle(cornerRadius: 16)
                        )
                }
            }
        }
    }

    // MARK: - Level information

    private var levelInformation: some View {
        glassPanel {
            VStack(spacing: 8) {
                Text("LEVEL \(currentLevel.rawValue)")
                    .font(.system(size: 12, weight: .black))
                    .tracking(2)
                    .foregroundStyle(currentLevel.glowColor)

                Text(currentLevel.title)
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(mainTextColor)

                Text(currentLevel.description)
                    .font(.system(size: 13))
                    .foregroundStyle(secondaryTextColor)
                    .multilineTextAlignment(.center)

                // Show special instructions for the new levels.
                if currentLevel == .L5 {
                    Text("WATCH THE CARDS, THEN REPEAT THE ORDER")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.yellow)
                        .multilineTextAlignment(.center)
                } else if currentLevel == .L6 {
                    Text("GREEN/CYAN = TARGET     RED = TRAP")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.red)
                } else if currentLevel == .L7 {
                    Text("HIT THE MINT BOSS 3 TIMES")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.mint)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Game board

    private var gameBoard: some View {
        let columns = Array(
            repeating: GridItem(.flexible(), spacing: 12),
            count: currentLevel.columnCount
        )

        return LazyVGrid(columns: columns, spacing: 12) {
            ForEach(cards) { card in
                Button {
                    handleTap(card.id)
                } label: {
                    cardView(card)
                }
                .buttonStyle(.plain)
                .disabled(!isPlaying || isIntermission || gameOver)
            }
        }
        .padding(.vertical, 8)
    }

    // MARK: - Individual card design

    private func cardView(_ card: Card) -> some View {
        let isActive = card.isLit || card.isHighlighted
        let cardColor: Color = {
            if card.isTrap { return .red }
            if card.isBoss { return .mint }
            if currentLevel == .L5 { return .yellow }
            return currentLevel.glowColor
        }()

        return RoundedRectangle(cornerRadius: 18)
            .fill(
                isActive
                ? cardColor.opacity(0.35)
                : (isDarkMode ? Color.white.opacity(0.07) : Color.white.opacity(0.8))
            )
            .overlay {
                RoundedRectangle(cornerRadius: 18)
                    .stroke(
                        isActive ? cardColor : .white.opacity(0.12),
                        lineWidth: isActive ? 2.5 : 1
                    )
            }
            .overlay {
                VStack(spacing: 5) {
                    if card.isTrap {
                        Image(systemName: "bolt.trianglebadge.exclamationmark.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(.red)
                    } else if card.isBoss {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 25))
                            .foregroundStyle(.mint)
                    } else if card.isHighlighted {
                        Image(systemName: "eye.fill")
                            .font(.system(size: 23))
                            .foregroundStyle(.yellow)
                    } else if card.isLit {
                        Image(systemName: "sparkle")
                            .font(.system(size: 24))
                            .foregroundStyle(cardColor)
                    } else {
                        Image(systemName: "circle")
                            .font(.system(size: 22))
                            .foregroundStyle(secondaryTextColor.opacity(0.35))
                    }
                }
            }
            .frame(height: currentLevel.cardCount <= 4 ? 105 : 82)
            .shadow(
                color: isActive ? cardColor.opacity(0.65) : .clear,
                radius: isActive ? 14 : 0
            )
            .scaleEffect(isActive ? 1.04 : 1.0)
            .rotation3DEffect(
                .degrees(isActive ? 4 : 0),
                axis: (x: 1, y: 1, z: 0)
            )
            .animation(.spring(response: 0.25), value: isActive)
    }

    // MARK: - Instructions below the board

    private var instructionText: some View {
        Text(instructionMessage)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(secondaryTextColor)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)
    }

    private var instructionMessage: String {
        switch currentLevel {
        case .L1, .L2, .L3, .L4:
            return "Tap the glowing cards. Avoid tapping empty cards."
        case .L5:
            if isMemoryPlayback {
                return "Watch carefully and remember the sequence."
            }
            return "Repeat the glowing card sequence in the same order."
        case .L6:
            return "Hit the glowing targets. Do not touch red trap cards."
        case .L7:
            return "Find the moving boss and hit it three times."
        }
    }

    // MARK: - Intermission panel

    private var intermissionPanel: some View {
        glassPanel {
            VStack(spacing: 14) {
                Text("LEVEL \(pendingLevel?.rawValue ?? currentLevel.rawValue)")
                    .font(.system(size: 13, weight: .black))
                    .tracking(2)
                    .foregroundStyle(pendingLevel?.glowColor ?? .cyan)

                Text("GET READY!")
                    .font(.system(size: 27, weight: .black, design: .rounded))
                    .foregroundStyle(mainTextColor)

                Text("\(Int(ceil(intermissionRemaining)))")
                    .font(.system(size: 55, weight: .black, design: .rounded))
                    .foregroundStyle(.cyan)
                    .contentTransition(.numericText())

                Text("NEXT LEVEL STARTING")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(2)
                    .foregroundStyle(secondaryTextColor)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
        }
    }

    // MARK: - Result panel

    private var resultPanel: some View {
        glassPanel {
            VStack(spacing: 14) {
                Image(systemName: lives == 0 ? "heart.slash.fill" : "trophy.fill")
                    .font(.system(size: 45))
                    .foregroundStyle(.yellow)

                Text("ROUND COMPLETE")
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(mainTextColor)

                Text("Your score: \(score)")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.cyan)

                Text("Best score: \(currentHighScore)")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(secondaryTextColor)

                Text("Correct taps: \(correctTaps)  •  Wrong taps: \(wrongTaps)")
                    .font(.system(size: 12))
                    .foregroundStyle(secondaryTextColor)

                Text(resultSuggestion)
                    .font(.system(size: 13, weight: .medium))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(mainTextColor)
                    .padding(.vertical, 6)

                Button {
                    startGame()
                } label: {
                    Text("PLAY AGAIN")
                        .font(.system(size: 14, weight: .black))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(.blue, in: RoundedRectangle(cornerRadius: 15))
                }
            }
        }
    }

    private var resultSuggestion: String {
        if score >= 50 && correctTaps > wrongTaps {
            return "Excellent performance! Try another round and beat your best score."
        } else if score >= 25 {
            return "Great effort! Keep practising to improve your reaction speed."
        } else if score >= 10 {
            return "Good start! Focus on accuracy and try again."
        } else {
            return "Keep practising. Watch the targets carefully before tapping."
        }
    }

    // MARK: - Settings sheet

    private var settingsSheet: some View {
        NavigationStack {
            VStack(spacing: 22) {
                Text("Choose your round duration")
                    .font(.system(size: 17, weight: .bold))

                ForEach([30, 60, 90], id: \.self) { duration in
                    Button {
                        roundLength = duration
                        showSettings = false
                    } label: {
                        HStack {
                            Text("\(duration) Seconds")
                                .font(.system(size: 16, weight: .bold))

                            Spacer()

                            if roundLength == duration {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(.green)
                            }
                        }
                        .foregroundStyle(mainTextColor)
                        .padding()
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
                    }
                }

                Spacer()
            }
            .padding(20)
            .navigationTitle("Game Settings")
            .navigationBarTitleDisplayMode(.inline)
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
    }

    // MARK: - Start game

    private func startGame() {
        score = 0
        lives = 3
        elapsedTime = 0

        correctTaps = 0
        wrongTaps = 0

        currentLevel = .L1
        isPlaying = true
        gameOver = false

        isIntermission = false
        pendingLevel = nil
        intermissionRemaining = 5

        clearTargets()
        resetSpecialLevelStates()

        createCards()
        nextSpawnTime = 0.5

        playHaptic(.medium)
    }

    // MARK: - Create cards

    private func createCards() {
        cards = (0..<currentLevel.cardCount).map {
            Card(id: $0)
        }
    }

    // MARK: - Main game update

    private func updateGame() {
        guard isPlaying, !gameOver else { return }

        // During the 5-second break, gameplay time is paused.
        if isIntermission {
            intermissionRemaining -= 0.05

            if intermissionRemaining <= 0 {
                finishIntermission()
            }

            return
        }

        elapsedTime += 0.05

        // End the round when its selected time is finished.
        if elapsedTime >= Double(roundLength) {
            endGame()
            return
        }

        // Move to the next level when its allocated time is finished.
        if currentLevel != .L7,
           elapsedTime >= levelEndTime(currentLevel) {
            beginIntermission(Level(rawValue: currentLevel.rawValue + 1)!)
            return
        }

        // Run the special gameplay for the current level.
        switch currentLevel {
        case .L1, .L2, .L3, .L4:
            updateNormalLevel()

        case .L5:
            updateMemoryLevel()

        case .L6:
            updateDangerLevel()

        case .L7:
            updateBossLevel()
        }
    }

    // MARK: - Normal levels 1 to 4

    private func updateNormalLevel() {
        var expired: [Int] = []

        for id in activeTargets {
            targetTimers[id, default: 0] -= 0.05

            if targetTimers[id, default: 0] <= 0 {
                expired.append(id)
            }
        }

        if !expired.isEmpty {
            wrongTaps += expired.count
            loseLife()
            return
        }

        if activeTargets.isEmpty {
            nextSpawnTime -= 0.05

            if nextSpawnTime <= 0 {
                spawnNormalTargets()
            }
        }
    }

    private func spawnNormalTargets() {
        guard !cards.isEmpty else { return }

        let availableIDs = Array(0..<cards.count).shuffled()
        let count = min(currentLevel.targetCount, availableIDs.count)

        let selected = Array(availableIDs.prefix(count))

        activeTargets = Set(selected)

        for id in selected {
            targetTimers[id] = currentLevel.litWindow
        }

        updateCardStates()
        nextSpawnTime = currentLevel.spawnInterval
    }

    // MARK: - Level 5: Memory Flash

    // Shows a sequence of three cards, one after another.
    private func updateMemoryLevel() {
        if memorySequence.isEmpty {
            startMemoryChallenge()
            return
        }

        // Display the sequence before allowing the player to tap.
        if isMemoryPlayback {
            memoryClock += 0.05

            if memoryClock >= 0.65 {
                memoryClock = 0
                memoryPlaybackIndex += 1

                if memoryPlaybackIndex >= memorySequence.count {
                    isMemoryPlayback = false
                    isMemoryInput = true

                    for index in cards.indices {
                        cards[index].isHighlighted = false
                    }
                } else {
                    highlightMemoryCard()
                }
            }
        }
    }

    private func startMemoryChallenge() {
        guard currentLevel == .L5 else { return }

        memorySequence = (0..<3).map {
            _ in Int.random(in: 0..<cards.count)
        }

        memoryInputIndex = 0
        memoryPlaybackIndex = 0
        memoryClock = 0

        isMemoryPlayback = true
        isMemoryInput = false

        highlightMemoryCard()
    }

    private func highlightMemoryCard() {
        for index in cards.indices {
            cards[index].isHighlighted = false
        }

        guard memoryPlaybackIndex < memorySequence.count else { return }

        let selectedID = memorySequence[memoryPlaybackIndex]

        if cards.indices.contains(selectedID) {
            cards[selectedID].isHighlighted = true
        }

        playHaptic(.light)
    }

    private func handleMemoryTap(_ id: Int) {
        guard isMemoryInput else { return }

        let expectedID = memorySequence[memoryInputIndex]

        if id == expectedID {
            correctTaps += 1
            score += 2
            memoryInputIndex += 1

            playHaptic(.light)

            if memoryInputIndex >= memorySequence.count {
                score += 5

                playHaptic(.success)

                memorySequence = []
                isMemoryInput = false
                isMemoryPlayback = false

                for index in cards.indices {
                    cards[index].isHighlighted = false
                }
            }
        } else {
            wrongTaps += 1
            loseLife()

            if isPlaying {
                memorySequence = []
                isMemoryInput = false
                isMemoryPlayback = false
            }
        }
    }

    // MARK: - Level 6: Danger Zone

    // Two targets and one red trap appear together.
    private func updateDangerLevel() {
        var expiredTargets: [Int] = []

        for id in activeTargets {
            targetTimers[id, default: 0] -= 0.05

            if targetTimers[id, default: 0] <= 0 {
                expiredTargets.append(id)
            }
        }

        if !expiredTargets.isEmpty {
            wrongTaps += expiredTargets.count
            loseLife()
            return
        }

        if activeTargets.isEmpty {
            nextSpawnTime -= 0.05

            if nextSpawnTime <= 0 {
                spawnDangerChallenge()
            }
        }
    }

    private func spawnDangerChallenge() {
        guard cards.count >= 3 else { return }

        let shuffledIDs = Array(0..<cards.count).shuffled()

        activeTargets = Set(shuffledIDs.prefix(2))
        trapCards = Set(shuffledIDs.dropFirst(2).prefix(1))

        for id in activeTargets {
            targetTimers[id] = currentLevel.litWindow
        }

        updateCardStates()
        nextSpawnTime = currentLevel.spawnInterval
    }

    // MARK: - Level 7: Boss Rush

    // The boss moves after every successful hit.
    // The player must hit it three times to complete a boss challenge.
    private func updateBossLevel() {
        if bossCardID == nil {
            spawnBoss()
            return
        }

        bossTimer -= 0.05

        if bossTimer <= 0 {
            wrongTaps += 1
            loseLife()
        }
    }

    private func spawnBoss() {
        guard !cards.isEmpty else { return }

        let id = Int.random(in: 0..<cards.count)

        bossCardID = id
        bossTimer = currentLevel.litWindow

        updateCardStates()
    }

    private func handleBossTap(_ id: Int) {
        guard let currentBossID = bossCardID else { return }

        if id == currentBossID {
            correctTaps += 1
            score += 2
            bossHits += 1

            playHaptic(.medium)

            if bossHits >= 3 {
                score += 5
                bossHits = 0
                playHaptic(.success)
            }

            bossCardID = nil
            updateCardStates()
            spawnBoss()

        } else {
            wrongTaps += 1
            loseLife()
        }
    }

    // MARK: - Handle card taps

    private func handleTap(_ id: Int) {
        guard isPlaying, !isIntermission, !gameOver else { return }

        switch currentLevel {

        case .L1, .L2, .L3, .L4:
            if activeTargets.contains(id) {
                score += 1
                correctTaps += 1

                activeTargets.remove(id)
                targetTimers.removeValue(forKey: id)

                updateCardStates()
                playHaptic(.light)
            } else {
                wrongTaps += 1
                loseLife()
            }

        case .L5:
            handleMemoryTap(id)

        case .L6:
            if trapCards.contains(id) {
                wrongTaps += 1
                loseLife()

            } else if activeTargets.contains(id) {
                score += 1
                correctTaps += 1

                activeTargets.remove(id)
                targetTimers.removeValue(forKey: id)

                updateCardStates()
                playHaptic(.light)

                // The next challenge appears after both targets are hit.
                if activeTargets.isEmpty {
                    trapCards.removeAll()
                    updateCardStates()
                    nextSpawnTime = currentLevel.spawnInterval
                }

            } else {
                wrongTaps += 1
                loseLife()
            }

        case .L7:
            handleBossTap(id)
        }
    }

    // MARK: - Update card appearance

    private func updateCardStates() {
        for index in cards.indices {
            let id = cards[index].id

            cards[index].isLit = activeTargets.contains(id)
            cards[index].isTrap = trapCards.contains(id)
            cards[index].isBoss = bossCardID == id
        }
    }

    // MARK: - Clear targets

    private func clearTargets() {
        activeTargets.removeAll()
        targetTimers.removeAll()
        trapCards.removeAll()
        bossCardID = nil

        for index in cards.indices {
            cards[index].isLit = false
            cards[index].isTrap = false
            cards[index].isBoss = false
            cards[index].isHighlighted = false
        }
    }

    // MARK: - Reset special level state

    private func resetSpecialLevelStates() {
        memorySequence = []
        memoryInputIndex = 0
        memoryPlaybackIndex = 0
        memoryClock = 0
        isMemoryPlayback = false
        isMemoryInput = false

        bossHits = 0
        bossTimer = 0
    }

    // MARK: - Lose a life

    private func loseLife() {
        lives -= 1

        clearTargets()
        resetSpecialLevelStates()

        playHaptic(.error)

        if lives <= 0 {
            lives = 0
            endGame()
        } else {
            nextSpawnTime = 1.0
        }
    }

    // MARK: - Level transition

    private func beginIntermission(_ nextLevel: Level) {
        clearTargets()
        resetSpecialLevelStates()

        pendingLevel = nextLevel
        intermissionRemaining = 5
        isIntermission = true

        playHaptic(.success)
    }

    private func finishIntermission() {
        guard let nextLevel = pendingLevel else { return }

        currentLevel = nextLevel

        isIntermission = false
        pendingLevel = nil

        createCards()
        clearTargets()
        resetSpecialLevelStates()

        nextSpawnTime = 0.5

        playHaptic(.success)
    }

    // MARK: - End game and save score

    private func endGame() {
        isPlaying = false
        gameOver = true
        isIntermission = false

        clearTargets()

        switch roundLength {
        case 30:
            highScore30 = max(highScore30, score)
        case 60:
            highScore60 = max(highScore60, score)
        default:
            highScore90 = max(highScore90, score)
        }

        playHaptic(.success)
    }

    // MARK: - Haptic feedback

    private func playHaptic(_ type: HapticType) {
        switch type {
        case .light:
            UIImpactFeedbackGenerator(style: .light).impactOccurred()

        case .medium:
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()

        case .success:
            UINotificationFeedbackGenerator().notificationOccurred(.success)

        case .error:
            UINotificationFeedbackGenerator().notificationOccurred(.error)
        }
    }

    private enum HapticType {
        case light
        case medium
        case success
        case error
    }
}

// MARK: - Preview

#Preview {
    LightItUpView(isDarkMode: true)
}
