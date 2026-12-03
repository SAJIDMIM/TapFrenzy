
import Foundation

// MARK: - One trivia question

struct TriviaQuestion: Identifiable, Codable {

    // Unique ID for each question.
    var id: UUID

    // The question displayed to the player.
    let question: String

    // The correct answer.
    let correctAnswer: String

    // The three incorrect answers.
    let incorrectAnswers: [String]

    // The question category.
    let category: String

    // The question difficulty.
    let difficulty: String

    // All four answers in a shuffled order.
    // This order is saved for offline play.
    var answers: [String]

    // MARK: - API and cache coding keys

    enum CodingKeys: String, CodingKey {
        case id
        case question
        case correctAnswer = "correct_answer"
        case incorrectAnswers = "incorrect_answers"
        case category
        case difficulty
        case answers
    }

    // MARK: - Decode question from API or cache

    init(from decoder: Decoder) throws {

        let container = try decoder.container(keyedBy: CodingKeys.self)

        // Use saved ID or create a new one.
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()

        // Decode question and remove HTML entities.
        question = try container
            .decode(String.self, forKey: .question)
            .decodedTriviaHTML

        correctAnswer = try container
            .decode(String.self, forKey: .correctAnswer)
            .decodedTriviaHTML

        incorrectAnswers = try container
            .decode([String].self, forKey: .incorrectAnswers)
            .map { $0.decodedTriviaHTML }

        category = try container
            .decode(String.self, forKey: .category)
            .decodedTriviaHTML

        difficulty = try container
            .decode(String.self, forKey: .difficulty)

        // Keep saved answer order when loading cached questions.
        if let savedAnswers = try container.decodeIfPresent(
            [String].self,
            forKey: .answers
        ) {
            answers = savedAnswers
        } else {
            answers = ([correctAnswer] + incorrectAnswers).shuffled()
        }
    }

    // MARK: - Save question to offline cache

    func encode(to encoder: Encoder) throws {

        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(id, forKey: .id)
        try container.encode(question, forKey: .question)
        try container.encode(correctAnswer, forKey: .correctAnswer)
        try container.encode(incorrectAnswers, forKey: .incorrectAnswers)
        try container.encode(category, forKey: .category)
        try container.encode(difficulty, forKey: .difficulty)
        try container.encode(answers, forKey: .answers)
    }
}

// MARK: - Open Trivia Database response

struct TriviaResponse: Decodable {

    let responseCode: Int
    let results: [TriviaQuestion]

    enum CodingKeys: String, CodingKey {
        case responseCode = "response_code"
        case results
    }
}

// MARK: - Unique HTML entity decoder

extension String {

    // Unique name prevents conflicts with another decodedHTML extension.
    var decodedTriviaHTML: String {

        var result = self

        // Decode commonly used HTML entities.
        let replacements: [String: String] = [
            "&quot;": "\"",
            "&#34;": "\"",
            "&apos;": "'",
            "&#039;": "'",
            "&#39;": "'",
            "&amp;": "&",
            "&lt;": "<",
            "&gt;": ">",
            "&nbsp;": " ",
            "&eacute;": "é",
            "&Eacute;": "É",
            "&uuml;": "ü",
            "&ouml;": "ö",
            "&ntilde;": "ñ",
            "&rsquo;": "’",
            "&lsquo;": "‘",
            "&rdquo;": "”",
            "&ldquo;": "“",
            "&mdash;": "—",
            "&ndash;": "–"
        ]

        for (entity, character) in replacements {

            result = result.replacingOccurrences(
                of: entity,
                with: character
            )
        }

        // Decode numeric HTML entities, such as &#233; and &#xE9;.
        let pattern = #"&#(?:x([0-9A-Fa-f]+)|([0-9]+));"#

        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return result
        }

        let matches = regex.matches(
            in: result,
            range: NSRange(result.startIndex..., in: result)
        )

        // Replace from the end to preserve earlier string positions.
        for match in matches.reversed() {

            guard let fullRange = Range(match.range, in: result) else {
                continue
            }

            var number: UInt32?

            // Decode hexadecimal entities.
            if match.range(at: 1).location != NSNotFound,
               let hexRange = Range(match.range(at: 1), in: result) {

                number = UInt32(result[hexRange], radix: 16)

            // Decode decimal entities.
            } else if match.range(at: 2).location != NSNotFound,
                      let decimalRange = Range(match.range(at: 2), in: result) {

                number = UInt32(result[decimalRange])
            }

            // Convert the number into a Unicode character.
            if let number,
               let scalar = UnicodeScalar(number) {

                result.replaceSubrange(
                    fullRange,
                    with: String(scalar)
                )
            }
        }

        return result
    }
}
