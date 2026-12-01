
import Foundation

// MARK: - Trivia Network Service

struct TriviaService {

    private let apiURL =
        "https://opentdb.com/api.php?amount=10&type=multiple"

    private let maximumAttempts = 3

    // MARK: - Fetch Questions

    func fetchQuestions() async throws -> [TriviaQuestion] {

        guard let url = URL(string: apiURL) else {
            throw URLError(.badURL)
        }

        var lastError: Error = URLError(.unknown)

        for attempt in 1...maximumAttempts {

            try Task.checkCancellation()

            do {

                var request = URLRequest(url: url)

                request.httpMethod = "GET"
                request.timeoutInterval = 20

                request.setValue(
                    "application/json",
                    forHTTPHeaderField: "Accept"
                )

                let (data, response) = try await URLSession.shared.data(
                    for: request
                )

                guard let httpResponse = response as? HTTPURLResponse else {
                    throw URLError(.badServerResponse)
                }

                guard (200...299).contains(httpResponse.statusCode) else {

                    if httpResponse.statusCode >= 500 {
                        throw URLError(.badServerResponse)
                    }

                    throw URLError(.badServerResponse)
                }

                let decodedResponse = try JSONDecoder().decode(
                    TriviaResponse.self,
                    from: data
                )

                switch decodedResponse.response_code {

                case 0:

                    guard !decodedResponse.results.isEmpty else {
                        throw URLError(.zeroByteResource)
                    }

                    return decodedResponse.results

                case 1:
                    throw URLError(.resourceUnavailable)

                case 5:
                    throw URLError(.cannotConnectToHost)

                default:
                    throw URLError(.cannotParseResponse)
                }

            } catch {

                lastError = error

                if Task.isCancelled {
                    throw CancellationError()
                }

                // Do not retry non-network decoding or API errors.
                if let urlError = error as? URLError {

                    let retryableErrors: Set<URLError.Code> = [
                        .timedOut,
                        .networkConnectionLost,
                        .notConnectedToInternet,
                        .cannotConnectToHost,
                        .cannotFindHost,
                        .dnsLookupFailed,
                        .badServerResponse
                    ]

                    guard retryableErrors.contains(urlError.code) else {
                        throw error
                    }

                } else {
                    throw error
                }

                // Stop after the final attempt.
                if attempt == maximumAttempts {
                    break
                }

                // Wait before retrying: 1 second, then 2 seconds.
                try await Task.sleep(
                    nanoseconds: UInt64(attempt) * 1_000_000_000
                )
            }
        }

        throw lastError
    }
}
