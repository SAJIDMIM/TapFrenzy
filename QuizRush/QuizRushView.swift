import SwiftUI
import Combine

// MARK: - Main Quiz Rush View

struct QuizRushView: View {

    // Receive the theme setting from HomeView.
    let isDarkMode: Bool

    // Create and manage the quiz ViewModel.
    @StateObject private var viewModel = QuizViewModel()

    // Background animation.
    @State private var animateBackground = false

    // Timer publisher: sends an event every second.
    private let quizTimer = Timer
        .publish(every: 1, on: .main, in: .common)
        .autoconnect()

    // MARK: Theme colors

    private var backgroundColor: Color {
        isDarkMode
        ? Color(red: 0.025, green: 0.035, blue: 0.09)
        : Color(red: 0.94, green: 0.96, blue: 1.0)
    }

    private var primaryText: Color {
        isDarkMode ? .white : Color(red: 0.08, green: 0.10, blue: 0.20)
    }

    private var secondaryText: Color {
        isDarkMode ? .white.opacity(0.65) : .black.opacity(0.55)
    }

    private let neonBlue = Color(red: 0.20, green: 0.65, blue: 1.0)
    private let neonPurple = Color(red: 0.65, green: 0.35, blue: 1.0)
    private let neonPink = Color(red: 1.0, green: 0.25, blue: 0.65)
    private let neonGreen = Color(red: 0.20, green: 0.95, blue: 0.65)

    // MARK: Body

    var body: some View {

        ZStack {

            // Main background.
            backgroundColor
                .ignoresSafeArea()

            // Animated neon background.
            animatedBackground

            // Display the correct screen.
            Group {

                switch viewModel.screenState {

                case .setup:
                    setupScreen

                case .loading:
                    loadingScreen

                case .failed:
                    errorScreen

                case .playing:
                    gameScreen

                case .finished:
                    resultScreen
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }

        // Keep the selected theme consistent with HomeView.
        .preferredColorScheme(isDarkMode ? .dark : .light)

        // Run the game timer while playing.
        .onReceive(quizTimer) { _ in
            viewModel.tick()
        }

        // Animate the background.
        .onAppear {
            withAnimation(
                .easeInOut(duration: 4)
                    .repeatForever(autoreverses: true)
            ) {
                animateBackground = true
            }
        }

        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Animated Background

    private var animatedBackground: some View {

        GeometryReader { geometry in

            ZStack {

                Circle()
                    .fill(neonBlue.opacity(isDarkMode ? 0.16 : 0.12))
                    .frame(width: 230, height: 230)
                    .blur(radius: 65)
                    .offset(
                        x: animateBackground ? -120 : 100,
                        y: animateBackground ? -250 : -100
                    )

                Circle()
                    .fill(neonPurple.opacity(isDarkMode ? 0.18 : 0.12))
                    .frame(width: 250, height: 250)
                    .blur(radius: 75)
                    .offset(
                        x: animateBackground ? 130 : -100,
                        y: animateBackground ? 230 : 100
                    )

                Circle()
                    .fill(neonPink.opacity(0.08))
                    .frame(width: 180, height: 180)
                    .blur(radius: 65)
                    .offset(
                        x: animateBackground ? 120 : -100,
                        y: geometry.size.height * 0.1
                    )
            }
            .frame(
                width: geometry.size.width,
                height: geometry.size.height
            )
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    // MARK: - Reusable Glass Card

    private func glassCard<Content: View>(
        @ViewBuilder content: () -> Content
    ) -> some View {

        content()
            .padding(20)
            .background {

                RoundedRectangle(cornerRadius: 26)
                    .fill(.ultraThinMaterial)
                    .overlay {

                        RoundedRectangle(cornerRadius: 26)
                            .stroke(
                                isDarkMode
                                ? Color.white.opacity(0.15)
                                : Color.white.opacity(0.8),
                                lineWidth: 1
                            )
                    }
                    .shadow(
                        color: neonBlue.opacity(0.12),
                        radius: 18,
                        y: 8
                    )
            }
    }

    // MARK: - Header

    private var header: some View {

        HStack {

            VStack(alignment: .leading, spacing: 5) {

                Text("QUIZ RUSH")
                    .font(.system(size: 27, weight: .black, design: .rounded))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [neonBlue, neonPurple, neonPink],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )

                Text("Challenge your knowledge")
                    .font(.caption)
                    .foregroundColor(secondaryText)
            }

            Spacer()

            Image(systemName: "brain.head.profile")
                .font(.system(size: 27, weight: .bold))
                .foregroundColor(neonBlue)
                .padding(14)
                .background(.ultraThinMaterial, in: Circle())
                .overlay {
                    Circle()
                        .stroke(neonBlue.opacity(0.4), lineWidth: 1)
                }
                .shadow(color: neonBlue.opacity(0.3), radius: 12)
        }
    }

    // MARK: - Setup Screen

    private var setupScreen: some View {

        ScrollView(showsIndicators: false) {

            VStack(spacing: 25) {

                header

                // Main introduction card.
                glassCard {

                    VStack(spacing: 15) {

                        Image(systemName: "bolt.circle.fill")
                            .font(.system(size: 65))
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(neonBlue, neonPurple)
                            .shadow(color: neonBlue.opacity(0.5), radius: 15)

                        Text("Ready for the Challenge?")
                            .font(.system(size: 23, weight: .bold, design: .rounded))
                            .foregroundColor(primaryText)
                            .multilineTextAlignment(.center)

                        Text("Answer 10 questions, build your streak and earn bonus points!")
                            .font(.subheadline)
                            .foregroundColor(secondaryText)
                            .multilineTextAlignment(.center)

                        HStack(spacing: 12) {

                            infoPill(
                                icon: "questionmark.circle.fill",
                                title: "10 Questions"
                            )

                            infoPill(
                                icon: "clock.fill",
                                title: "60 Seconds Each"
                            )
                        }
                    }
                    .frame(maxWidth: .infinity)
                }

                // Category and difficulty selection.
                glassCard {

                    VStack(alignment: .leading, spacing: 20) {

                        Text("CUSTOMIZE YOUR GAME")
                            .font(.caption.weight(.heavy))
                            .tracking(1.5)
                            .foregroundColor(neonBlue)

                        // Category picker.
                        VStack(alignment: .leading, spacing: 8) {

                            Label("Category", systemImage: "square.grid.2x2.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(primaryText)

                            Picker(
                                "Category",
                                selection: $viewModel.selectedCategory
                            ) {

                                ForEach(QuizCategory.allCases) { category in

                                    Text(category.title)
                                        .tag(category)
                                }
                            }
                            .pickerStyle(.menu)
                            .tint(neonBlue)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(12)
                            .background(
                                isDarkMode
                                ? Color.white.opacity(0.07)
                                : Color.black.opacity(0.04),
                                in: RoundedRectangle(cornerRadius: 14)
                            )
                        }

                        // Difficulty picker.
                        VStack(alignment: .leading, spacing: 8) {

                            Label("Difficulty", systemImage: "chart.bar.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundColor(primaryText)

                            Picker(
                                "Difficulty",
                                selection: $viewModel.selectedDifficulty
                            ) {

                                ForEach(QuizDifficulty.allCases) { difficulty in

                                    Text(difficulty.title)
                                        .tag(difficulty)
                                }
                            }
                            .pickerStyle(.segmented)
                        }
                    }
                }

                // Scoring information.
                glassCard {

                    VStack(alignment: .leading, spacing: 13) {

                        Text("HOW TO SCORE")
                            .font(.caption.weight(.heavy))
                            .tracking(1.5)
                            .foregroundColor(neonPurple)

                        scoringRow(
                            icon: "checkmark.circle.fill",
                            title: "Correct answer",
                            detail: "+10 points",
                            color: neonGreen
                        )

                        scoringRow(
                            icon: "bolt.fill",
                            title: "Speed bonus",
                            detail: "+2 for every second remaining",
                            color: neonBlue
                        )

                        scoringRow(
                            icon: "flame.fill",
                            title: "Streak bonus",
                            detail: "+5 for each consecutive correct answer after the first",
                            color: neonPink
                        )

                        scoringRow(
                            icon: "xmark.circle.fill",
                            title: "Wrong answer",
                            detail: "-5 points",
                            color: .red
                        )
                    }
                }

                // Start button.
                Button {
                    viewModel.startQuiz()
                } label: {

                    HStack(spacing: 12) {

                        Text("START QUIZ")

                        Image(systemName: "arrow.right.circle.fill")
                    }
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 19)
                    .background(
                        LinearGradient(
                            colors: [neonBlue, neonPurple],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        in: RoundedRectangle(cornerRadius: 20)
                    )
                    .shadow(color: neonBlue.opacity(0.4), radius: 15, y: 8)
                }
                .buttonStyle(Quiz3DButtonStyle())

                Spacer(minLength: 20)
            }
            .padding(.top, 10)
        }
    }

    // MARK: - Small Information Pill

    private func infoPill(
        icon: String,
        title: String
    ) -> some View {

        HStack(spacing: 6) {

            Image(systemName: icon)
                .foregroundColor(neonBlue)

            Text(title)
                .foregroundColor(primaryText)
        }
        .font(.caption.weight(.semibold))
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            isDarkMode
            ? Color.white.opacity(0.07)
            : Color.black.opacity(0.04),
            in: Capsule()
        )
    }

    // MARK: - Scoring Row

    private func scoringRow(
        icon: String,
        title: String,
        detail: String,
        color: Color
    ) -> some View {

        HStack(alignment: .top, spacing: 12) {

            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(color)
                .frame(width: 25)

            VStack(alignment: .leading, spacing: 3) {

                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundColor(primaryText)

                Text(detail)
                    .font(.caption)
                    .foregroundColor(secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
    }

    // MARK: - Loading Screen

    private var loadingScreen: some View {

        VStack(spacing: 25) {

            Spacer()

            ZStack {

                Circle()
                    .stroke(neonBlue.opacity(0.15), lineWidth: 8)
                    .frame(width: 100, height: 100)

                ProgressView()
                    .progressViewStyle(
                        CircularProgressViewStyle(tint: neonBlue)
                    )
                    .scaleEffect(2)
            }

            Text("Preparing Your Quiz...")
                .font(.title2.bold())
                .foregroundColor(primaryText)

            Text("Getting 10 questions ready for you.")
                .font(.subheadline)
                .foregroundColor(secondaryText)

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Error Screen

    private var errorScreen: some View {

        VStack(spacing: 22) {

            Spacer()

            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 60))
                .foregroundColor(neonPink)
                .shadow(color: neonPink.opacity(0.4), radius: 15)

            Text("Unable to Load Questions")
                .font(.title2.bold())
                .foregroundColor(primaryText)
                .multilineTextAlignment(.center)

            Text(viewModel.errorMessage)
                .font(.subheadline)
                .foregroundColor(secondaryText)
                .multilineTextAlignment(.center)

            // Try the API again.
            Button {
                viewModel.startQuiz()
            } label: {

                Label("Try Again", systemImage: "arrow.clockwise")
                    .font(.headline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        LinearGradient(
                            colors: [neonBlue, neonPurple],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        in: RoundedRectangle(cornerRadius: 16)
                    )
            }
            .buttonStyle(Quiz3DButtonStyle())

            // Use saved questions if available.
            if viewModel.canUseCachedQuestions {

                Button {
                    viewModel.loadCachedQuestions()
                } label: {

                    Label(
                        "Play Saved Questions Offline",
                        systemImage: "internaldrive.fill"
                    )
                    .font(.headline)
                    .foregroundColor(neonGreen)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        neonGreen.opacity(0.12),
                        in: RoundedRectangle(cornerRadius: 16)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(neonGreen.opacity(0.4), lineWidth: 1)
                    }
                }
                .buttonStyle(Quiz3DButtonStyle())
            }

            Button("Back to Setup") {
                viewModel.playAgain()
            }
            .foregroundColor(secondaryText)
            .padding(.top, 5)

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Game Screen

    private var gameScreen: some View {

        ScrollView(showsIndicators: false) {

            VStack(spacing: 20) {

                header

                // Score and question information.
                HStack(spacing: 12) {

                    gameStatCard(
                        title: "SCORE",
                        value: "\(viewModel.score)",
                        icon: "star.fill",
                        color: neonBlue
                    )

                    gameStatCard(
                        title: "STREAK",
                        value: "\(viewModel.streak)",
                        icon: "flame.fill",
                        color: neonPink
                    )

                    gameStatCard(
                        title: "QUESTION",
                        value: "\(viewModel.questionNumber)/10",
                        icon: "questionmark.circle.fill",
                        color: neonPurple
                    )
                }

                // Round progress bar.
                VStack(alignment: .leading, spacing: 8) {

                    HStack {

                        Text("ROUND PROGRESS")
                            .font(.caption.weight(.heavy))
                            .foregroundColor(secondaryText)

                        Spacer()

                        Text("\(Int(viewModel.progress * 100))%")
                            .font(.caption.bold())
                            .foregroundColor(neonBlue)
                    }

                    ProgressView(value: viewModel.progress)
                        .tint(neonBlue)
                }

                // Countdown timer.
                timerCard

                // Question.
                if let question = viewModel.currentQuestion {

                    glassCard {

                        VStack(spacing: 14) {

                            Text(question.category.uppercased())
                                .font(.caption.weight(.heavy))
                                .tracking(1.2)
                                .foregroundColor(neonBlue)
                                .multilineTextAlignment(.center)

                            Text(question.difficulty.capitalized)
                                .font(.caption.weight(.semibold))
                                .foregroundColor(secondaryText)

                            Text(question.question)
                                .font(.system(
                                    size: 21,
                                    weight: .bold,
                                    design: .rounded
                                ))
                                .foregroundColor(primaryText)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.vertical, 12)
                        }
                        .frame(maxWidth: .infinity)
                    }

                    // Answer buttons.
                    VStack(spacing: 12) {

                        ForEach(question.answers, id: \.self) { answer in

                            answerButton(
                                answer: answer,
                                question: question
                            )
                        }
                    }

                    // Answer feedback.
                    if !viewModel.feedbackMessage.isEmpty {

                        Text(viewModel.feedbackMessage)
                            .font(.subheadline.weight(.heavy))
                            .foregroundColor(
                                viewModel.lastAnswerWasCorrect
                                ? neonGreen
                                : neonPink
                            )
                            .multilineTextAlignment(.center)
                            .padding(.vertical, 8)
                            .transition(.scale.combined(with: .opacity))
                    }
                }

                Spacer(minLength: 20)
            }
            .padding(.top, 10)
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: viewModel.currentQuestionIndex)
    }

    // MARK: - Game Stat Card

    private func gameStatCard(
        title: String,
        value: String,
        icon: String,
        color: Color
    ) -> some View {

        VStack(spacing: 8) {

            Image(systemName: icon)
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(color)

            Text(value)
                .font(.system(size: 21, weight: .black, design: .rounded))
                .foregroundColor(primaryText)
                .contentTransition(.numericText())

            Text(title)
                .font(.system(size: 9, weight: .heavy))
                .tracking(1)
                .foregroundColor(secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .stroke(color.opacity(0.25), lineWidth: 1)
        }
    }

    // MARK: - Timer Card

    private var timerCard: some View {

        glassCard {

            VStack(spacing: 12) {

                HStack {

                    Label("TIME LEFT", systemImage: "clock.fill")
                        .font(.caption.weight(.heavy))
                        .foregroundColor(secondaryText)

                    Spacer()

                    Text("\(viewModel.timeRemaining) SECONDS")
                        .font(.system(size: 17, weight: .black, design: .rounded))
                        .foregroundColor(
                            viewModel.timeRemaining <= 10
                            ? .red
                            : neonGreen
                        )
                        .contentTransition(.numericText())
                }

                // Countdown progress.
                GeometryReader { geometry in

                    ZStack(alignment: .leading) {

                        Capsule()
                            .fill(
                                isDarkMode
                                ? Color.white.opacity(0.10)
                                : Color.black.opacity(0.07)
                            )

                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: viewModel.timeRemaining <= 10
                                    ? [.red, .orange]
                                    : [neonBlue, neonGreen],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(
                                width: geometry.size.width * viewModel.timerProgress
                            )
                    }
                }
                .frame(height: 12)
                .animation(.linear(duration: 0.25), value: viewModel.timeRemaining)
            }
        }
    }

    // MARK: - Answer Button

    private func answerButton(
        answer: String,
        question: TriviaQuestion
    ) -> some View {

        let isSelected = viewModel.selectedAnswer == answer
        let isCorrectAnswer = answer == question.correctAnswer

        let buttonColor: Color = {

            if viewModel.isAnswerLocked {

                if isCorrectAnswer {
                    return neonGreen
                }

                if isSelected {
                    return .red
                }
            }

            return neonBlue
        }()

        return Button {

            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                viewModel.selectAnswer(answer)
            }

        } label: {

            HStack(spacing: 12) {

                Image(systemName: answerIcon(
                    answer: answer,
                    question: question
                ))
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(buttonColor)

                Text(answer)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(primaryText)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 5)

                if viewModel.isAnswerLocked && isCorrectAnswer {

                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(neonGreen)

                } else if viewModel.isAnswerLocked && isSelected && !isCorrectAnswer {

                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.red)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {

                RoundedRectangle(cornerRadius: 18)
                    .fill(.ultraThinMaterial)
                    .overlay {

                        RoundedRectangle(cornerRadius: 18)
                            .stroke(
                                buttonColor.opacity(
                                    isSelected || (viewModel.isAnswerLocked && isCorrectAnswer)
                                    ? 0.9
                                    : 0.25
                                ),
                                lineWidth: 1.5
                            )
                    }
                    .shadow(
                        color: buttonColor.opacity(
                            isSelected ? 0.25 : 0.08
                        ),
                        radius: 10
                    )
            }
        }
        .buttonStyle(Quiz3DButtonStyle())
        .disabled(viewModel.isAnswerLocked)
    }

    // MARK: - Answer Icons

    private func answerIcon(
        answer: String,
        question: TriviaQuestion
    ) -> String {

        if viewModel.isAnswerLocked && answer == question.correctAnswer {
            return "checkmark.circle.fill"
        }

        if viewModel.isAnswerLocked && answer == viewModel.selectedAnswer {
            return "xmark.circle.fill"
        }

        return "circle"
    }

    // MARK: - Result Screen

    private var resultScreen: some View {

        ScrollView(showsIndicators: false) {

            VStack(spacing: 24) {

                header

                glassCard {

                    VStack(spacing: 15) {

                        Image(systemName: "trophy.fill")
                            .font(.system(size: 75))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.yellow, .orange],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .shadow(color: .orange.opacity(0.4), radius: 18)

                        Text("QUIZ COMPLETED!")
                            .font(.system(size: 24, weight: .black, design: .rounded))
                            .foregroundColor(primaryText)

                        Text("Great job! Here are your results.")
                            .font(.subheadline)
                            .foregroundColor(secondaryText)

                        Text("\(viewModel.score)")
                            .font(.system(size: 58, weight: .black, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [neonBlue, neonPurple],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )

                        Text("TOTAL POINTS")
                            .font(.caption.weight(.heavy))
                            .tracking(2)
                            .foregroundColor(secondaryText)
                    }
                    .frame(maxWidth: .infinity)
                }

                // Result statistics.
                HStack(spacing: 12) {

                    resultStat(
                        title: "CORRECT",
                        value: "\(viewModel.correctAnswers)",
                        icon: "checkmark.circle.fill",
                        color: neonGreen
                    )

                    resultStat(
                        title: "WRONG",
                        value: "\(viewModel.wrongAnswers)",
                        icon: "xmark.circle.fill",
                        color: .red
                    )

                    resultStat(
                        title: "BEST STREAK",
                        value: "\(viewModel.bestStreak)",
                        icon: "flame.fill",
                        color: neonPink
                    )
                }

                // Accuracy calculation.
                glassCard {

                    VStack(spacing: 10) {

                        Text("YOUR ACCURACY")
                            .font(.caption.weight(.heavy))
                            .tracking(1.5)
                            .foregroundColor(secondaryText)

                        Text(
                            "\(Int(Double(viewModel.correctAnswers) / 10.0 * 100))%"
                        )
                        .font(.system(size: 36, weight: .black, design: .rounded))
                        .foregroundColor(neonGreen)

                        ProgressView(
                            value: Double(viewModel.correctAnswers) / 10.0
                        )
                        .tint(neonGreen)
                    }
                    .frame(maxWidth: .infinity)
                }

                // Return to setup.
                Button {

                    viewModel.playAgain()

                } label: {

                    HStack {

                        Image(systemName: "arrow.clockwise")

                        Text("PLAY AGAIN")
                    }
                    .font(.system(size: 17, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 19)
                    .background(
                        LinearGradient(
                            colors: [neonBlue, neonPurple],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        in: RoundedRectangle(cornerRadius: 20)
                    )
                    .shadow(color: neonBlue.opacity(0.4), radius: 15, y: 8)
                }
                .buttonStyle(Quiz3DButtonStyle())

                Spacer(minLength: 20)
            }
            .padding(.top, 10)
        }
    }

    // MARK: - Result Statistic

    private func resultStat(
        title: String,
        value: String,
        icon: String,
        color: Color
    ) -> some View {

        VStack(spacing: 8) {

            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(color)

            Text(value)
                .font(.system(size: 25, weight: .black, design: .rounded))
                .foregroundColor(primaryText)

            Text(title)
                .font(.system(size: 9, weight: .heavy))
                .tracking(0.5)
                .foregroundColor(secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 17)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .stroke(color.opacity(0.25), lineWidth: 1)
        }
    }
}

// MARK: - 3D Button Animation

struct Quiz3DButtonStyle: ButtonStyle {

    func makeBody(configuration: Configuration) -> some View {

        configuration.label

            // Slightly shrink the button when pressed.
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)

            // Add a 3D rotation effect.
            .rotation3DEffect(
                .degrees(configuration.isPressed ? 3 : 0),
                axis: (x: 1, y: 0, z: 0)
            )

            // Animate the button movement.
            .animation(
                .spring(response: 0.25, dampingFraction: 0.55),
                value: configuration.isPressed
            )
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        QuizRushView(isDarkMode: true)
    }
}
