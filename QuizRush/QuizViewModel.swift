
import SwiftUI
import Combine

@MainActor
final class QuizViewModel: ObservableObject {

    // MARK: - View State

    enum ViewState {
        case loading
        case loaded
        case failed(String)
        case finished
    }

    // MARK: - Published Properties

    @Published private(set) var questions: [TriviaQuestion] = []
    @Published private(set) var currentIndex = 0
    @Published private(set) var score = 0
    @Published private(set) var streak = 0
    @Published private(set) var viewState: ViewState = .loading
    @Published private(set) var selectedAnswer: String?
    @Published private(set) var isCorrect: Bool?

    // MARK: - Services

    private let service = TriviaService()

    // MARK: - Tasks

    private var answerTask: Task<Void, Never>?
    private var activeLoadID = UUID()

    // MARK: - Current Question

    var currentQuestion: TriviaQuestion? {
        guard questions.indices.contains(currentIndex) else {
            return nil
        }

        return questions[currentIndex]
    }

    // MARK: - Progress

    var progress: Double {
        guard !questions.isEmpty else {
            return 0
        }

        return Double(currentIndex + 1) / Double(questions.count)
    }

    // MARK: - Load Questions

    func load() async {

        answerTask?.cancel()
        answerTask = nil

        let requestID = UUID()
        activeLoadID = requestID

        questions = []
        currentIndex = 0
        score = 0
        streak = 0
        selectedAnswer = nil
        isCorrect = nil
        viewState = .loading

        do {
            let fetchedQuestions = try await service.fetchQuestions()

            guard !Task.isCancelled,
                  activeLoadID == requestID else {
                return
            }

            guard !fetchedQuestions.isEmpty else {
                viewState = .failed(
                    "No questions were received. Please try again."
                )
                return
            }

            questions = fetchedQuestions
            viewState = .loaded

        } catch {

            guard !Task.isCancelled,
                  activeLoadID == requestID else {
                return
            }

            if let urlError = error as? URLError,
               urlError.code == .timedOut {

                viewState = .failed(
                    "The trivia server took too long to respond. Please try again."
                )

            } else {

                viewState = .failed(
                    "Unable to load questions. Check your internet connection and try again."
                )
            }
        }
    }

    // MARK: - Answer Question

    func answerQuestion(_ answer: String) {

        guard case .loaded = viewState,
              selectedAnswer == nil,
              let question = currentQuestion else {
            return
        }

        selectedAnswer = answer

        let correct = answer == question.correct_answer
        isCorrect = correct

        if correct {

            streak += 1
            score += 10 + ((streak - 1) * 5)

        } else {

            streak = 0
            score = max(0, score - 5)
        }

        answerTask?.cancel()

        answerTask = Task { [weak self] in

            do {
                try await Task.sleep(
                    nanoseconds: 1_000_000_000
                )
            } catch {
                return
            }

            guard !Task.isCancelled,
                  let self = self else {
                return
            }

            self.nextQuestion()
        }
    }

    // MARK: - Next Question

    func nextQuestion() {

        guard case .loaded = viewState,
              selectedAnswer != nil else {
            return
        }

        answerTask?.cancel()
        answerTask = nil

        if currentIndex + 1 < questions.count {

            currentIndex += 1
            selectedAnswer = nil
            isCorrect = nil

        } else {

            selectedAnswer = nil
            isCorrect = nil
            viewState = .finished
        }
    }

    // MARK: - Cancel Tasks

    func cancelPendingTasks() {

        answerTask?.cancel()
        answerTask = nil

        // Invalidate any outstanding network request.
        // Do not publish state changes from onDisappear.

        activeLoadID = UUID()
    }
}
