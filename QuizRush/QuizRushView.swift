
import SwiftUI
import Foundation

// MARK: - Quiz Rush Screen

struct QuizRushView: View {

    let isDarkMode: Bool

    @StateObject private var viewModel = QuizViewModel()

    // MARK: - Theme Colors

    private var backgroundColor: Color {
        isDarkMode
        ? Color(red: 0.06, green: 0.07, blue: 0.15)
        : Color(red: 0.96, green: 0.97, blue: 1.0)
    }

    private var primaryTextColor: Color {
        isDarkMode ? .white : .black
    }

    private var secondaryTextColor: Color {
        isDarkMode ? .gray : .secondary
    }

    private var cardBackgroundColor: Color {
        isDarkMode
        ? Color.white.opacity(0.08)
        : Color.black.opacity(0.06)
    }

    private var answerTextColor: Color {
        isDarkMode ? .white : .black
    }

    var body: some View {

        ZStack {

            backgroundColor
                .ignoresSafeArea()

            switch viewModel.viewState {

            case .loading:
                loadingView

            case .failed(let message):
                errorView(message)

            case .loaded:
                quizContent

            case .finished:
                resultView
            }
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
        .toolbar(.hidden, for: .navigationBar)
        .task {
            if viewModel.questions.isEmpty {
                await viewModel.load()
            }
        }
    }

    // MARK: - Loading Screen

    private var loadingView: some View {

        VStack(spacing: 22) {

            ProgressView()
                .tint(.purple)
                .scaleEffect(2)

            Text("Loading questions...")
                .font(.title2.bold())
                .foregroundColor(primaryTextColor)

            Text("Preparing your Quiz Rush")
                .font(.subheadline)
                .foregroundColor(secondaryTextColor)
        }
    }

    // MARK: - Error Screen

    private func errorView(_ message: String) -> some View {

        VStack(spacing: 22) {

            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 55))
                .foregroundColor(.red)

            Text("Oops!")
                .font(.largeTitle.bold())
                .foregroundColor(primaryTextColor)

            Text(message)
                .font(.body)
                .foregroundColor(secondaryTextColor)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 25)

            Button {
                Task {
                    await viewModel.load()
                }
            } label: {

                Text("Try Again")
                    .font(.headline)
                    .foregroundColor(.white)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color.purple)
                    .cornerRadius(15)
            }
            .padding(.horizontal, 30)
        }
        .padding()
    }

    // MARK: - Main Quiz Content

    private var quizContent: some View {

        VStack(spacing: 22) {

            HStack {

                Text("⚡ Quiz Rush")
                    .font(.largeTitle.bold())
                    .foregroundColor(primaryTextColor)

                Spacer()

                Text(
                    "Q \(viewModel.currentIndex + 1) of \(viewModel.questions.count)"
                )
                .font(.subheadline.bold())
                .foregroundColor(secondaryTextColor)
            }

            // Score and Streak

            HStack(spacing: 15) {

                statCard(
                    title: "SCORE",
                    value: "\(viewModel.score)",
                    icon: "star.fill",
                    color: .yellow
                )

                statCard(
                    title: "STREAK",
                    value: "\(viewModel.streak)",
                    icon: "flame.fill",
                    color: .orange
                )
            }

            // Progress

            VStack(alignment: .leading, spacing: 8) {

                ProgressView(value: viewModel.progress)
                    .tint(.purple)

                Text(
                    "\(viewModel.currentIndex + 1) OF \(viewModel.questions.count) QUESTIONS"
                )
                .font(.caption2.bold())
                .tracking(1)
                .foregroundColor(secondaryTextColor)
            }

            // Question

            if let question = viewModel.currentQuestion {

                Text(question.category.decodedHTML.uppercased())
                    .font(.caption.bold())
                    .tracking(1.5)
                    .foregroundColor(.purple)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )

                Text(question.question.decodedHTML)
                    .font(.title2.bold())
                    .foregroundColor(primaryTextColor)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .leading
                    )
                    .fixedSize(
                        horizontal: false,
                        vertical: true
                    )
                    .padding(.vertical, 8)

                // Answer Buttons

                VStack(spacing: 13) {

                    ForEach(question.allAnswers, id: \.self) { answer in

                        Button {

                            viewModel.answerQuestion(answer)

                        } label: {

                            HStack {

                                Text(answer.decodedHTML)
                                    .font(.headline)
                                    .multilineTextAlignment(.leading)

                                Spacer()

                                if viewModel.selectedAnswer == answer {

                                    Image(
                                        systemName: viewModel.isCorrect == true
                                        ? "checkmark.circle.fill"
                                        : "xmark.circle.fill"
                                    )
                                    .font(.title3)
                                }
                            }
                            .foregroundColor(answerTextColor)
                            .padding(18)
                            .frame(maxWidth: .infinity)
                            .background(answerColor(answer))
                            .cornerRadius(15)
                            .overlay {

                                RoundedRectangle(cornerRadius: 15)
                                    .stroke(
                                        isDarkMode
                                        ? Color.white.opacity(0.10)
                                        : Color.black.opacity(0.10),
                                        lineWidth: 1
                                    )
                            }
                        }
                        .buttonStyle(.plain)
                        .disabled(viewModel.selectedAnswer != nil)
                    }
                }

                // Answer Feedback

                if let correct = viewModel.isCorrect {

                    Text(
                        correct
                        ? "🎉 Correct! Great job!"
                        : "❌ Incorrect! Keep going!"
                    )
                    .font(.headline)
                    .foregroundColor(correct ? .green : .red)
                    .padding(.top, 5)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(22)
    }

    // MARK: - Answer Colors

    private func answerColor(_ answer: String) -> Color {

        guard viewModel.selectedAnswer != nil else {
            return isDarkMode
            ? Color.white.opacity(0.10)
            : Color.black.opacity(0.06)
        }

        if answer == viewModel.currentQuestion?.correct_answer {
            return Color.green.opacity(0.75)
        }

        if answer == viewModel.selectedAnswer {
            return Color.red.opacity(0.75)
        }

        return isDarkMode
        ? Color.white.opacity(0.07)
        : Color.black.opacity(0.04)
    }

    // MARK: - Statistics Cards

    private func statCard(
        title: String,
        value: String,
        icon: String,
        color: Color
    ) -> some View {

        VStack(spacing: 9) {

            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)

            Text(value)
                .font(.title.bold())
                .foregroundColor(primaryTextColor)

            Text(title)
                .font(.caption.bold())
                .foregroundColor(secondaryTextColor)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(cardBackgroundColor)
        .cornerRadius(15)
    }

    // MARK: - Result Screen

    private var resultView: some View {

        VStack(spacing: 25) {

            Image(systemName: "trophy.fill")
                .font(.system(size: 75))
                .foregroundColor(.yellow)

            Text("Quiz Completed!")
                .font(.largeTitle.bold())
                .foregroundColor(primaryTextColor)

            Text("YOUR FINAL SCORE")
                .font(.caption.bold())
                .tracking(2)
                .foregroundColor(secondaryTextColor)

            Text("\(viewModel.score)")
                .font(.system(size: 60, weight: .black))
                .foregroundColor(.yellow)

            Text(
                "You answered all \(viewModel.questions.count) questions!"
            )
            .foregroundColor(primaryTextColor)

            Button {

                Task {
                    await viewModel.load()
                }

            } label: {

                HStack {

                    Image(systemName: "arrow.clockwise")

                    Text("Play Again")
                }
                .font(.headline)
                .foregroundColor(.white)
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.purple)
                .cornerRadius(15)
            }
            .padding(.horizontal, 30)
        }
        .padding()
    }
}

// MARK: - Lightweight HTML Decoder

extension String {

    var decodedHTML: String {

        let entities: [String: String] = [
            "&quot;": "\"",
            "&apos;": "'",
            "&#39;": "'",
            "&amp;": "&",
            "&lt;": "<",
            "&gt;": ">",
            "&nbsp;": " ",
            "&ldquo;": "\"",
            "&rdquo;": "\"",
            "&lsquo;": "'",
            "&rsquo;": "'",
            "&mdash;": "—",
            "&ndash;": "–",
            "&hellip;": "…"
        ]

        var result = self

        for (entity, replacement) in entities {
            result = result.replacingOccurrences(
                of: entity,
                with: replacement
            )
        }

        // Decode numeric HTML entities.

        let pattern = "&#(?:x([0-9a-fA-F]+)|([0-9]+));"

        guard let regex = try? NSRegularExpression(
            pattern: pattern
        ) else {
            return result
        }

        let nsString = result as NSString

        let matches = regex.matches(
            in: result,
            range: NSRange(
                location: 0,
                length: nsString.length
            )
        )

        for match in matches.reversed() {

            let numberString: String
            let radix: Int

            if match.range(at: 1).location != NSNotFound {

                numberString = nsString.substring(
                    with: match.range(at: 1)
                )

                radix = 16

            } else {

                numberString = nsString.substring(
                    with: match.range(at: 2)
                )

                radix = 10
            }

            if let number = UInt32(
                numberString,
                radix: radix
            ), let scalar = UnicodeScalar(number) {

                result = (result as NSString).replacingCharacters(
                    in: match.range,
                    with: String(scalar)
                )
            }
        }

        return result
    }
}
