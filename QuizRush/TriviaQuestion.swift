
import Foundation

// MARK: - Open Trivia DB Response

struct TriviaResponse: Decodable {
    let response_code: Int
    let results: [TriviaQuestion]
}

// MARK: - Individual Question Model

struct TriviaQuestion: Decodable, Identifiable {

    let id: UUID

    let category: String
    let type: String
    let difficulty: String
    let question: String

    let correct_answer: String
    let incorrect_answers: [String]

    let allAnswers: [String]

    enum CodingKeys: String, CodingKey {
        case category
        case type
        case difficulty
        case question
        case correct_answer
        case incorrect_answers
    }

    init(from decoder: Decoder) throws {

        let container = try decoder.container(
            keyedBy: CodingKeys.self
        )

        id = UUID()

        category = try container.decode(
            String.self,
            forKey: .category
        )

        type = try container.decode(
            String.self,
            forKey: .type
        )

        difficulty = try container.decode(
            String.self,
            forKey: .difficulty
        )

        question = try container.decode(
            String.self,
            forKey: .question
        )

        correct_answer = try container.decode(
            String.self,
            forKey: .correct_answer
        )

        incorrect_answers = try container.decode(
            [String].self,
            forKey: .incorrect_answers
        )

        allAnswers = (
            incorrect_answers + [correct_answer]
        ).shuffled()
    }
}
