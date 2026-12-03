import Foundation
import SwiftUI
import Combine

// MARK: - Quiz screen states

enum QuizScreenState {
    case setup
    case loading
    case failed
    case playing
    case finished
}

// MARK: - Category options

enum QuizCategory: Int, CaseIterable, Identifiable {

    case any = 0
    case generalKnowledge = 9
    case books = 10
    case film = 11
    case music = 12
    case television = 14
    case videoGames = 15
    case scienceNature = 17
    case computers = 18
    case mathematics = 19
    case sports = 21
    case geography = 22
    case history = 23
    case animals = 27

    var id: Int { rawValue }

    var title: String {

        switch self {
        case .any: return "Any Category"
        case .generalKnowledge: return "General Knowledge"
        case .books: return "Books"
        case .film: return "Film"
        case .music: return "Music"
        case .television: return "Television"
        case .videoGames: return "Video Games"
        case .scienceNature: return "Science & Nature"
        case .computers: return "Computers"
        case .mathematics: return "Mathematics"
        case .sports: return "Sports"
        case .geography: return "Geography"
        case .history: return "History"
        case .animals: return "Animals"
        }
    }
}

// MARK: - Difficulty options

enum QuizDifficulty: String, CaseIterable, Identifiable {

    case any = "any"
    case easy = "easy"
    case medium = "medium"
    case hard = "hard"

    var id: String { rawValue }

    var title: String {

        switch self {
        case .any: return "Any Difficulty"
        case .easy: return "Easy"
        case .medium: return "Medium"
        case .hard: return "Hard"
        }
    }
}

// MARK: - Quiz View Model

@MainActor
final class QuizViewModel: ObservableObject {

    // MARK: Published properties

    @Published private(set) var screenState: QuizScreenState = .setup

    @Published private(set) var questions: [TriviaQuestion] = []

    @Published private(set) var currentQuestionIndex = 0

    @Published private(set) var score = 0

    @Published private(set) var correctAnswers = 0

    @Published private(set) var wrongAnswers = 0

    @Published private(set) var streak = 0

    @Published private(set) var bestStreak = 0

    @Published private(set) var timeRemaining = 60

    @Published private(set) var selectedAnswer: String?

    @Published private(set) var feedbackMessage = ""

    @Published private(set) var isAnswerLocked = false

    @Published private(set) var canUseCachedQuestions = false

    @Published private(set) var errorMessage = ""

    @Published private(set) var lastAnswerWasCorrect = false

    // MARK: Player selections

    @Published var selectedCategory: QuizCategory = .any

    @Published var selectedDifficulty: QuizDifficulty = .any

    // MARK: Private properties

    private let triviaService = TriviaService()

    private var questionAdvanceTask: Task<Void, Never>?

    // Each question gets 60 seconds.
    let questionTimeLimit = 60

    // The game always contains 10 questions.
    let totalQuestions = 10

    // MARK: Current question

    var currentQuestion: TriviaQuestion? {

        guard questions.indices.contains(currentQuestionIndex) else {
            return nil
        }

        return questions[currentQuestionIndex]
    }

    // MARK: Progress

    var questionNumber: Int {
        currentQuestionIndex + 1
    }

    var progress: Double {
        Double(questionNumber) / Double(totalQuestions)
    }

    var timerProgress: Double {
        Double(timeRemaining) / Double(questionTimeLimit)
    }

    // MARK: Load questions from API

    func startQuiz() {

        questionAdvanceTask?.cancel()

        screenState = .loading
        errorMessage = ""
        canUseCachedQuestions = false

        // Remember the selected options.
        let category = selectedCategory.rawValue == 0
            ? nil
            : selectedCategory.rawValue

        let difficulty = selectedDifficulty.rawValue == "any"
            ? nil
            : selectedDifficulty.rawValue

        Task {

            do {

                let downloadedQuestions = try await triviaService.fetchQuestions(
                    category: category,
                    difficulty: difficulty
                )

                // Start the game after successful loading.
                questions = downloadedQuestions
                resetGameValues()
                screenState = .playing

            } catch {

                // Show the offline option if cached questions exist.
                errorMessage = error.localizedDescription
                canUseCachedQuestions = triviaService.hasCachedQuestions()
                screenState = .failed
            }
        }
    }

    // MARK: Load cached questions

    func loadCachedQuestions() {

        questionAdvanceTask?.cancel()

        guard let cachedQuestions = triviaService.getCachedQuestions() else {
            errorMessage = "No saved questions are available. Please connect to the internet."
            screenState = .failed
            return
        }

        questions = cachedQuestions
        resetGameValues()
        screenState = .playing
    }

    // MARK: Reset game values

    private func resetGameValues() {

        currentQuestionIndex = 0

        score = 0
        correctAnswers = 0
        wrongAnswers = 0

        streak = 0
        bestStreak = 0

        timeRemaining = questionTimeLimit

        selectedAnswer = nil
        feedbackMessage = ""

        isAnswerLocked = false
        lastAnswerWasCorrect = false
    }

    // MARK: Countdown timer

    func tick() {

        // The timer only runs while the game is active.
        guard screenState == .playing,
              !isAnswerLocked else {
            return
        }

        if timeRemaining > 0 {
            timeRemaining -= 1
        }

        // Automatically handle a question when time runs out.
        if timeRemaining <= 0 {
            handleTimeExpired()
        }
    }

    // MARK: Select an answer

    func selectAnswer(_ answer: String) {

        // Prevent selecting multiple answers.
        guard screenState == .playing,
              !isAnswerLocked,
              let question = currentQuestion else {
            return
        }

        isAnswerLocked = true
        selectedAnswer = answer

        if answer == question.correctAnswer {

            // Correct answer.
            lastAnswerWasCorrect = true
            correctAnswers += 1
            streak += 1

            bestStreak = max(bestStreak, streak)

            // Give 10 base points.
            let basePoints = 10

            // Give 2 bonus points for every remaining second.
            // Example: 30 seconds remaining = 60 bonus points.
            let speedBonus = timeRemaining * 2

            // Give an extra bonus for building a streak.
            let streakBonus = max(0, (streak - 1) * 5)

            score += basePoints + speedBonus + streakBonus

            feedbackMessage = "CORRECT! +\(basePoints + speedBonus + streakBonus) POINTS"

        } else {

            // Incorrect answer.
            lastAnswerWasCorrect = false
            wrongAnswers += 1

            // Reset the streak.
            streak = 0

            // Deduct 5 points, but never allow a negative score.
            score = max(0, score - 5)

            feedbackMessage = "WRONG ANSWER! -5 POINTS"
        }

        // Move to the next question after a short delay.
        advanceToNextQuestionAfterDelay()
    }

    // MARK: Handle timeout

    private func handleTimeExpired() {

        guard !isAnswerLocked else {
            return
        }

        isAnswerLocked = true
        lastAnswerWasCorrect = false

        streak = 0

        feedbackMessage = "TIME'S UP!"

        // No points are awarded for an unanswered question.
        // The game continues automatically.
        advanceToNextQuestionAfterDelay()
    }

    // MARK: Move to the next question

    private func advanceToNextQuestionAfterDelay() {

        questionAdvanceTask?.cancel()

        questionAdvanceTask = Task {

            // Briefly show the answer feedback.
            try? await Task.sleep(nanoseconds: 1_000_000_000)

            guard !Task.isCancelled else {
                return
            }

            moveToNextQuestion()
        }
    }

    private func moveToNextQuestion() {

        if currentQuestionIndex + 1 < questions.count {

            // Continue to the next question.
            currentQuestionIndex += 1

            // Reset the timer for the next question.
            timeRemaining = questionTimeLimit

            selectedAnswer = nil
            feedbackMessage = ""

            isAnswerLocked = false
            lastAnswerWasCorrect = false

        } else {

            // Finish after all 10 questions.
            screenState = .finished
        }
    }

    // MARK: Play again

    func playAgain() {

        questionAdvanceTask?.cancel()

        // Return to category and difficulty selection.
        questions = []
        resetGameValues()

        canUseCachedQuestions = triviaService.hasCachedQuestions()

        screenState = .setup
    }
}
