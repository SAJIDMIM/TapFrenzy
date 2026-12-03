import Foundation

// MARK: - Trivia API service

final class TriviaService {

    // Open Trivia Database API address.
    private let baseURL = "https://opentdb.com/api.php"

    // Key used to save questions on the device.
    private let cacheKey = "QuizRush_CachedQuestions"

    // MARK: Download questions

    func fetchQuestions(
        category: Int?,
        difficulty: String?
    ) async throws -> [TriviaQuestion] {

        // Build the API URL safely.
        var components = URLComponents(string: baseURL)

        var queryItems = [
            URLQueryItem(name: "amount", value: "10"),
            URLQueryItem(name: "type", value: "multiple")
        ]

        // Add a category only if the player selected one.
        if let category, category != 0 {
            queryItems.append(
                URLQueryItem(name: "category", value: String(category))
            )
        }

        // Add difficulty only if the player selected one.
        if let difficulty, difficulty != "any" {
            queryItems.append(
                URLQueryItem(name: "difficulty", value: difficulty)
            )
        }

        components?.queryItems = queryItems

        guard let url = components?.url else {
            throw TriviaServiceError.invalidURL
        }

        // Prepare the network request.
        var request = URLRequest(url: url)

        // Stop waiting if the request takes longer than 5 seconds.
        request.timeoutInterval = 5

        request.httpMethod = "GET"
        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )

        // Download the API response.
        let (data, response) = try await URLSession.shared.data(for: request)

        // Check the HTTP response.
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw TriviaServiceError.serverError
        }

        // Decode the JSON response.
        let triviaResponse = try JSONDecoder().decode(
            TriviaResponse.self,
            from: data
        )

        // Check the API response code.
        guard triviaResponse.responseCode == 0 else {

            switch triviaResponse.responseCode {
            case 1:
                throw TriviaServiceError.noQuestions
            case 2:
                throw TriviaServiceError.invalidParameters
            case 5:
                throw TriviaServiceError.rateLimited
            default:
                throw TriviaServiceError.apiError(
                    triviaResponse.responseCode
                )
            }
        }

        // Make sure the API returned 10 questions.
        guard triviaResponse.results.count == 10 else {
            throw TriviaServiceError.incompleteQuestions
        }

        // Save the successful questions for offline use.
        saveQuestionsToCache(triviaResponse.results)

        return triviaResponse.results
    }

    // MARK: Save questions to UserDefaults

    private func saveQuestionsToCache(_ questions: [TriviaQuestion]) {

        do {
            let data = try JSONEncoder().encode(questions)

            UserDefaults.standard.set(data, forKey: cacheKey)

        } catch {
            print("Quiz Rush cache saving error: \(error.localizedDescription)")
        }
    }

    // MARK: Retrieve cached questions

    func getCachedQuestions() -> [TriviaQuestion]? {

        guard let data = UserDefaults.standard.data(forKey: cacheKey) else {
            return nil
        }

        do {
            let questions = try JSONDecoder().decode(
                [TriviaQuestion].self,
                from: data
            )

            // Only accept a complete 10-question round.
            guard questions.count == 10 else {
                return nil
            }

            return questions

        } catch {
            print("Quiz Rush cache reading error: \(error.localizedDescription)")
            return nil
        }
    }

    // MARK: Check whether offline questions exist

    func hasCachedQuestions() -> Bool {
        return getCachedQuestions() != nil
    }
}

// MARK: - Service errors

enum TriviaServiceError: LocalizedError {

    case invalidURL
    case serverError
    case noQuestions
    case invalidParameters
    case rateLimited
    case incompleteQuestions
    case apiError(Int)

    var errorDescription: String? {

        switch self {

        case .invalidURL:
            return "The question URL could not be created."

        case .serverError:
            return "The trivia server is temporarily unavailable."

        case .noQuestions:
            return "No questions were found for this selection. Try another category or difficulty."

        case .invalidParameters:
            return "The selected category or difficulty is not valid."

        case .rateLimited:
            return "Too many requests. Please wait a moment and try again."

        case .incompleteQuestions:
            return "The server did not return all 10 questions."

        case .apiError(let code):
            return "The trivia API returned an error. Code: \(code)."
        }
    }
}
