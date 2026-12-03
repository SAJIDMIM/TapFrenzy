
import SwiftUI
import Combine
import UIKit

// MARK: - Game Phase

enum GamePhase {
    case idle
    case playing
    case over
}

// MARK: - Difficulty

enum GameDifficulty: String, CaseIterable, Identifiable {
    case easy = "Easy"
    case normal = "Normal"
    case hard = "Hard"

    var id: String { rawValue }

    var trapInterval: Double {
        switch self {
        case .easy: return 1.6
        case .normal: return 1.2
        case .hard: return 0.85
        }
    }

    var trapDenominator: Int {
        switch self {
        case .easy: return 5
        case .normal: return 4
        case .hard: return 3
        }
    }
}

// MARK: - Main Game View

struct ContentView: View {

    let isDarkMode: Bool

    // MARK: Animation

    @State private var glowAnimation = false
    @State private var buttonPulse = false
    @State private var backgroundAnimation = false

    // MARK: Theme Colors

    private var backgroundColor: Color {
        isDarkMode
        ? Color(red: 0.015, green: 0.025, blue: 0.075)
        : Color(red: 0.91, green: 0.95, blue: 1.0)
    }

    private var primaryTextColor: Color {
        isDarkMode ? .white : Color(red: 0.08, green: 0.10, blue: 0.20)
    }

    private var secondaryTextColor: Color {
        isDarkMode
        ? .white.opacity(0.65)
        : Color(red: 0.28, green: 0.33, blue: 0.48)
    }

    private var neonBlue: Color {
        Color(red: 0.05, green: 0.65, blue: 1.0)
    }

    private var neonPurple: Color {
        Color(red: 0.55, green: 0.25, blue: 1.0)
    }

    private var neonPink: Color {
        Color(red: 1.0, green: 0.15, blue: 0.55)
    }

    private var trapColor: Color {
        Color(red: 1.0, green: 0.12, blue: 0.22)
    }

    private var glassBorder: Color {
        isDarkMode
        ? Color.white.opacity(0.20)
        : Color.white.opacity(0.85)
    }

    // MARK: Settings

    @State private var selectedDuration = 10
    @State private var selectedDifficulty: GameDifficulty = .normal

    @AppStorage("tapFrenzyHapticsEnabled")
    private var hapticsEnabled = true

    private var gameDuration: Double {
        Double(selectedDuration)
    }

    // MARK: Timer

    private let timer = Timer.publish(
        every: 0.05,
        on: .main,
        in: .common
    ).autoconnect()

    // MARK: Game State

    @State private var phase: GamePhase = .idle

    @State private var score = 0
    @State private var timeRemaining: Double = 10

    @State private var comboCount = 0
    @State private var lastTapDate: Date?

    @State private var isTrap = false
    @State private var nextColorChange = Date()

    @State private var feedbackMessage = "Tap to start!"
    @State private var feedbackExpiresAt = Date.distantPast

    @State private var deadline = Date.distantFuture

    @State private var totalTaps = 0
    @State private var successfulTaps = 0

    @State private var isNewRecord = false

    // MARK: Saved Statistics

    @AppStorage("tapFrenzyBestScore5")
    private var bestScore5 = 0

    @AppStorage("tapFrenzyBestScore10")
    private var bestScore10 = 0

    @AppStorage("tapFrenzyBestScore20")
    private var bestScore20 = 0

    @AppStorage("tapFrenzyGamesPlayed")
    private var gamesPlayed = 0

    private var bestScore: Int {
        switch selectedDuration {
        case 5: return bestScore5
        case 20: return bestScore20
        default: return bestScore10
        }
    }

    private var accuracy: Int {
        guard totalTaps > 0 else { return 100 }
        return Int(Double(successfulTaps) / Double(totalTaps) * 100)
    }

    private var progress: Double {
        max(0, min(1, timeRemaining / gameDuration))
    }

    private var timerColor: Color {
        if timeRemaining > gameDuration * 0.6 {
            return .green
        } else if timeRemaining > gameDuration * 0.3 {
            return .orange
        } else {
            return trapColor
        }
    }

    // MARK: Main Interface

    var body: some View {
        ZStack {
            backgroundColor
                .ignoresSafeArea()

            animatedBackground

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    header
                    scoreSection
                    timerSection

                    if phase == .idle {
                        settingsSection
                    }

                    gameSection

                    if phase != .over {
                        statisticsSection
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 18)
                .padding(.bottom, 30)
            }
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
        .onAppear {
            timeRemaining = gameDuration
        }
        .onReceive(timer) { _ in
            updateGame()
        }
        .onChange(of: selectedDuration) { newValue in
            if phase == .idle {
                timeRemaining = Double(newValue)
            }
        }
        .onAppear {
            withAnimation(
                .easeInOut(duration: 3)
                .repeatForever(autoreverses: true)
            ) {
                glowAnimation = true
                backgroundAnimation = true
            }

            withAnimation(
                .easeInOut(duration: 1.2)
                .repeatForever(autoreverses: true)
            ) {
                buttonPulse = true
            }
        }
    }

    // MARK: Animated Background

    private var animatedBackground: some View {
        GeometryReader { geometry in
            ZStack {
                Circle()
                    .fill(neonPurple.opacity(isDarkMode ? 0.30 : 0.17))
                    .frame(width: 280, height: 280)
                    .blur(radius: 90)
                    .offset(
                        x: backgroundAnimation ? 130 : 70,
                        y: backgroundAnimation ? -260 : -200
                    )

                Circle()
                    .fill(neonBlue.opacity(isDarkMode ? 0.30 : 0.18))
                    .frame(width: 300, height: 300)
                    .blur(radius: 100)
                    .offset(
                        x: backgroundAnimation ? -130 : -70,
                        y: backgroundAnimation ? 260 : 200
                    )

                Circle()
                    .fill(neonPink.opacity(0.10))
                    .frame(width: 200, height: 200)
                    .blur(radius: 90)
                    .offset(x: 150, y: 100)
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    // MARK: Glass Panel Style

    private func glassPanel<Content: View>(
        glow: Color = .cyan,
        @ViewBuilder content: () -> Content
    ) -> some View {
        content()
            .padding(17)
            .background {
                RoundedRectangle(cornerRadius: 24)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: 24)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        glow.opacity(isDarkMode ? 0.10 : 0.07),
                                        Color.white.opacity(isDarkMode ? 0.04 : 0.35),
                                        .clear
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        glassBorder,
                                        glow.opacity(0.35),
                                        glassBorder.opacity(0.35)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.2
                            )
                    }
                    .shadow(
                        color: glow.opacity(isDarkMode ? 0.16 : 0.10),
                        radius: 18,
                        y: 8
                    )
            }
    }

    // MARK: Header

    private var header: some View {
        VStack(spacing: 9) {
            HStack(spacing: 9) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 25, weight: .black))
                    .foregroundStyle(.yellow)
                    .shadow(color: .yellow.opacity(0.8), radius: 12)

                Text("TAP FRENZY")
                    .font(.system(size: 29, weight: .black, design: .rounded))
                    .tracking(2)
                    .foregroundStyle(primaryTextColor)
                    .shadow(
                        color: neonBlue.opacity(0.4),
                        radius: 12
                    )
            }

            Text("TEST YOUR SPEED. BEAT YOUR BEST.")
                .font(.system(size: 10, weight: .bold))
                .tracking(2)
                .foregroundStyle(secondaryTextColor)

            HStack(spacing: 6) {
                Circle()
                    .fill(.cyan)
                    .frame(width: 6, height: 6)
                    .shadow(color: .cyan, radius: 5)

                Text("3D REFLEX CHALLENGE")
                    .font(.system(size: 9, weight: .black))
                    .tracking(2)
                    .foregroundStyle(.cyan)
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial)
            .clipShape(Capsule())
            .overlay {
                Capsule()
                    .stroke(.cyan.opacity(0.4), lineWidth: 1)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Score Section

    private var scoreSection: some View {
        glassPanel(glow: neonBlue) {
            HStack(spacing: 12) {
                VStack(spacing: 7) {
                    Text("SCORE")
                        .font(.caption.bold())
                        .tracking(2)
                        .foregroundStyle(secondaryTextColor)

                    Text("\(score)")
                        .font(.system(size: 45, weight: .black, design: .rounded))
                        .contentTransition(.numericText())
                        .foregroundStyle(primaryTextColor)
                        .shadow(color: neonBlue.opacity(0.55), radius: 12)
                }
                .frame(maxWidth: .infinity)

                Rectangle()
                    .fill(glassBorder)
                    .frame(width: 1, height: 58)

                VStack(spacing: 7) {
                    Text("BEST - \(selectedDuration)S")
                        .font(.caption.bold())
                        .tracking(1)
                        .foregroundStyle(secondaryTextColor)

                    Text("\(bestScore)")
                        .font(.system(size: 45, weight: .black, design: .rounded))
                        .foregroundStyle(.yellow)
                        .shadow(color: .yellow.opacity(0.45), radius: 12)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: Timer Section

    private var timerSection: some View {
        glassPanel(glow: timerColor) {
            VStack(spacing: 12) {
                HStack {
                    Label("TIME LEFT", systemImage: "timer")
                        .font(.caption.bold())
                        .tracking(1)
                        .foregroundStyle(secondaryTextColor)

                    Spacer()

                    Text("\(Int(ceil(timeRemaining)))s")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundStyle(timerColor)
                        .shadow(color: timerColor.opacity(0.5), radius: 10)
                }

                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(primaryTextColor.opacity(0.08))

                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        timerColor,
                                        timerColor.opacity(0.55)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geometry.size.width * progress)
                            .shadow(color: timerColor.opacity(0.8), radius: 8)
                            .animation(.linear(duration: 0.1), value: progress)
                    }
                }
                .frame(height: 11)
            }
        }
    }

    // MARK: Settings

    private var settingsSection: some View {
        glassPanel(glow: neonPurple) {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Image(systemName: "slider.horizontal.3")
                        .foregroundStyle(.cyan)

                    Text("GAME SETTINGS")
                        .font(.system(size: 13, weight: .black))
                        .tracking(1)
                        .foregroundStyle(primaryTextColor)

                    Spacer()

                    Text("CUSTOMIZE")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(secondaryTextColor)
                }

                VStack(alignment: .leading, spacing: 10) {
                    settingLabel("ROUND DURATION", icon: "clock")

                    Picker("Round Duration", selection: $selectedDuration) {
                        Text("5 sec").tag(5)
                        Text("10 sec").tag(10)
                        Text("20 sec").tag(20)
                    }
                    .pickerStyle(.segmented)
                    .tint(.cyan)
                }

                Divider().overlay(glassBorder)

                VStack(alignment: .leading, spacing: 10) {
                    settingLabel("DIFFICULTY LEVEL", icon: "speedometer")

                    Picker("Difficulty", selection: $selectedDifficulty) {
                        ForEach(GameDifficulty.allCases) { difficulty in
                            Text(difficulty.rawValue).tag(difficulty)
                        }
                    }
                    .pickerStyle(.segmented)
                    .tint(.purple)
                }

                Divider().overlay(glassBorder)

                Toggle(isOn: $hapticsEnabled) {
                    Label(
                        "Haptic Feedback",
                        systemImage: "iphone.radiowaves.left.and.right"
                    )
                    .font(.subheadline.bold())
                    .foregroundStyle(primaryTextColor)
                }
                .tint(.cyan)
            }
        }
    }

    private func settingLabel(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.caption.bold())
            .foregroundStyle(secondaryTextColor)
    }

    // MARK: Game Section

    private var gameSection: some View {
        VStack(spacing: 18) {
            if phase == .over {
                gameOverView
            } else {
                Text(feedbackMessage)
                    .font(.system(size: 16, weight: .black, design: .rounded))
                    .foregroundStyle(
                        feedbackMessage.contains("TRAP")
                        ? trapColor
                        : primaryTextColor
                    )
                    .shadow(
                        color: feedbackMessage.contains("TRAP")
                        ? trapColor.opacity(0.5)
                        : neonBlue.opacity(0.3),
                        radius: 10
                    )
                    .frame(height: 25)

                tapButton

                if phase == .playing {
                    HStack(spacing: 8) {
                        Image(systemName: "flame.fill")
                            .foregroundStyle(.orange)

                        Text("COMBO x\(comboCount)")
                            .font(.system(size: 15, weight: .black))
                            .foregroundStyle(primaryTextColor)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 11)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .overlay {
                        Capsule().stroke(.orange.opacity(0.5), lineWidth: 1)
                    }
                    .shadow(color: .orange.opacity(0.2), radius: 10)
                } else {
                    VStack(spacing: 7) {
                        Text("FIRST TAP STARTS THE GAME")
                            .font(.caption.bold())
                            .tracking(1)
                            .foregroundStyle(secondaryTextColor)

                        Text("Avoid red traps. Tap blue targets to score!")
                            .font(.system(size: 11))
                            .foregroundStyle(secondaryTextColor)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: 3D Neon Tap Button

    private var tapButton: some View {
        let showingTrap = phase == .playing && isTrap
        let buttonColor = showingTrap ? trapColor : neonBlue

        return Button {
            handleTap()
        } label: {
            ZStack {
                // Outer neon glow

                Circle()
                    .fill(buttonColor.opacity(0.10))
                    .frame(width: 270, height: 270)
                    .blur(radius: 15)

                Circle()
                    .stroke(buttonColor.opacity(0.35), lineWidth: 2)
                    .frame(width: 245, height: 245)

                Circle()
                    .stroke(buttonColor.opacity(0.15), lineWidth: 7)
                    .frame(width: 260, height: 260)
                    .blur(radius: 5)

                // Main 3D button

                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                buttonColor.opacity(0.65),
                                buttonColor,
                                buttonColor.opacity(0.65)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 205, height: 205)
                    .overlay {
                        Circle()
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        .white.opacity(0.8),
                                        .white.opacity(0.05),
                                        .black.opacity(0.15)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 3
                            )
                    }
                    .overlay(alignment: .top) {
                        Ellipse()
                            .fill(.white.opacity(0.20))
                            .frame(width: 115, height: 38)
                            .blur(radius: 13)
                            .offset(y: 12)
                    }
                    .shadow(
                        color: buttonColor.opacity(0.65),
                        radius: 24,
                        y: 12
                    )
                    .shadow(
                        color: .black.opacity(isDarkMode ? 0.35 : 0.12),
                        radius: 12,
                        y: 15
                    )

                VStack(spacing: 10) {
                    Image(
                        systemName: showingTrap
                        ? "exclamationmark.triangle.fill"
                        : "hand.tap.fill"
                    )
                    .font(.system(size: 42, weight: .black))

                    Text(showingTrap ? "TRAP!" : "TAP")
                        .font(.system(size: 31, weight: .black, design: .rounded))
                        .tracking(3)
                }
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.2), radius: 5)
            }
            .frame(width: 280, height: 280)
            .scaleEffect(
                phase == .playing
                ? (buttonPulse ? 1.025 : 0.985)
                : 0.97
            )
            .animation(.spring(response: 0.3), value: isTrap)
        }
        .buttonStyle(NeonPressStyle())
        .disabled(phase == .over)
        .accessibilityLabel("Tap Frenzy game button")
    }

    // MARK: Game Over

    private var gameOverView: some View {
        glassPanel(glow: isNewRecord ? .yellow : neonPurple) {
            VStack(spacing: 17) {
                Image(systemName: isNewRecord ? "trophy.fill" : "flag.checkered")
                    .font(.system(size: 55))
                    .foregroundStyle(.yellow)
                    .shadow(color: .yellow.opacity(0.6), radius: 18)

                Text(isNewRecord ? "NEW RECORD!" : "TIME'S UP!")
                    .font(.system(size: 29, weight: .black, design: .rounded))
                    .foregroundStyle(primaryTextColor)

                Text("YOUR FINAL SCORE")
                    .font(.caption.bold())
                    .tracking(2)
                    .foregroundStyle(secondaryTextColor)

                Text("\(score)")
                    .font(.system(size: 65, weight: .black, design: .rounded))
                    .foregroundStyle(primaryTextColor)
                    .shadow(color: neonBlue.opacity(0.45), radius: 15)

                HStack(spacing: 12) {
                    resultCard(
                        title: "ACCURACY",
                        value: "\(accuracy)%",
                        icon: "target"
                    )

                    resultCard(
                        title: "BEST SCORE",
                        value: "\(bestScore)",
                        icon: "crown.fill"
                    )
                }

                Text("\(selectedDuration) seconds • \(selectedDifficulty.rawValue) mode")
                    .font(.caption)
                    .foregroundStyle(secondaryTextColor)

                Button {
                    resetGame()
                } label: {
                    Label("PLAY AGAIN", systemImage: "arrow.clockwise")
                        .font(.system(size: 16, weight: .black))
                        .tracking(1)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 36)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(
                                colors: [neonBlue, neonPurple],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .clipShape(Capsule())
                        .overlay {
                            Capsule()
                                .stroke(.white.opacity(0.45), lineWidth: 1)
                        }
                        .shadow(color: neonBlue.opacity(0.45), radius: 15, y: 6)
                }
                .buttonStyle(NeonPressStyle())
            }
        }
    }

    private func resultCard(
        title: String,
        value: String,
        icon: String
    ) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(.cyan)

            Text(value)
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundStyle(primaryTextColor)

            Text(title)
                .font(.system(size: 9, weight: .bold))
                .tracking(1)
                .foregroundStyle(secondaryTextColor)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 17))
        .overlay {
            RoundedRectangle(cornerRadius: 17)
                .stroke(glassBorder, lineWidth: 1)
        }
    }

    // MARK: Statistics

    private var statisticsSection: some View {
        HStack(spacing: 12) {
            statisticCard(
                title: "GAMES PLAYED",
                value: "\(gamesPlayed)",
                icon: "gamecontroller.fill"
            )

            statisticCard(
                title: "BEST - \(selectedDuration)S",
                value: "\(bestScore)",
                icon: "crown.fill"
            )
        }
    }

    private func statisticCard(
        title: String,
        value: String,
        icon: String
    ) -> some View {
        glassPanel(glow: neonBlue) {
            VStack(spacing: 9) {
                Image(systemName: icon)
                    .foregroundStyle(.cyan)
                    .font(.title3)

                Text(value)
                    .font(.system(size: 25, weight: .black, design: .rounded))
                    .foregroundStyle(primaryTextColor)

                Text(title)
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1)
                    .foregroundStyle(secondaryTextColor)
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: Haptics

    private func playHaptic(
        _ style: UIImpactFeedbackGenerator.FeedbackStyle
    ) {
        guard hapticsEnabled else { return }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    // MARK: Handle Tap

    private func handleTap() {
        if phase == .over {
            return
        }

        if phase == .idle {
            startGame()
            return
        }

        let now = Date()

        if now >= deadline {
            finishGame()
            return
        }

        totalTaps += 1

        if isTrap {
            score = max(0, score - 2)
            comboCount = 0
            lastTapDate = nil

            feedbackMessage = "TRAP! -2 POINTS"
            feedbackExpiresAt = now.addingTimeInterval(0.8)

            playHaptic(.heavy)
        } else {
            successfulTaps += 1

            if let previousTap = lastTapDate,
               now.timeIntervalSince(previousTap) <= 0.75 {
                comboCount += 1
            } else {
                comboCount = 1
            }

            lastTapDate = now
            score += 1

            if comboCount % 5 == 0 {
                score += 3
                feedbackMessage = "COMBO BONUS +3!"
                playHaptic(.medium)
            } else {
                feedbackMessage = "+1 POINT"
                playHaptic(.light)
            }

            feedbackExpiresAt = now.addingTimeInterval(0.5)
        }
    }

    // MARK: Start Game

    private func startGame() {
        score = 0
        comboCount = 0
        lastTapDate = nil

        totalTaps = 0
        successfulTaps = 0

        isNewRecord = false
        timeRemaining = gameDuration
        isTrap = false

        deadline = Date().addingTimeInterval(gameDuration)

        nextColorChange = Date().addingTimeInterval(
            selectedDifficulty.trapInterval
        )

        gamesPlayed += 1
        feedbackMessage = "GO! GO! GO!"

        withAnimation(.spring()) {
            phase = .playing
        }
    }

    // MARK: Update Game

    private func updateGame() {
        guard phase == .playing else { return }

        let now = Date()

        timeRemaining = max(0, deadline.timeIntervalSince(now))

        if timeRemaining <= 0 {
            finishGame()
            return
        }

        if now >= nextColorChange {
            isTrap = Int.random(
                in: 1...selectedDifficulty.trapDenominator
            ) == 1

            nextColorChange = now.addingTimeInterval(
                selectedDifficulty.trapInterval
            )
        }

        if now >= feedbackExpiresAt {
            feedbackMessage = "KEEP TAPPING!"
        }
    }

    // MARK: Save Best Score

    private func saveBestScore() {
        switch selectedDuration {
        case 5:
            if score > bestScore5 {
                bestScore5 = score
                isNewRecord = true
            }

        case 20:
            if score > bestScore20 {
                bestScore20 = score
                isNewRecord = true
            }

        default:
            if score > bestScore10 {
                bestScore10 = score
                isNewRecord = true
            }
        }
    }

    // MARK: Finish Game

    private func finishGame() {
        guard phase == .playing else { return }

        timeRemaining = 0
        saveBestScore()

        if hapticsEnabled {
            UINotificationFeedbackGenerator()
                .notificationOccurred(.success)
        }

        withAnimation(.spring()) {
            phase = .over
        }
    }

    // MARK: Reset Game

    private func resetGame() {
        score = 0
        timeRemaining = gameDuration

        comboCount = 0
        lastTapDate = nil

        totalTaps = 0
        successfulTaps = 0

        isTrap = false
        isNewRecord = false

        feedbackMessage = "Tap to start!"
        feedbackExpiresAt = .distantPast
        deadline = .distantFuture

        withAnimation(.spring()) {
            phase = .idle
        }
    }
}

// MARK: - Neon Button Press Animation

struct NeonPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.93 : 1.0)
            .brightness(configuration.isPressed ? 0.12 : 0)
            .animation(
                .spring(response: 0.25, dampingFraction: 0.55),
                value: configuration.isPressed
            )
    }
}

// MARK: - Preview

#Preview {
    ContentView(isDarkMode: false)
}
