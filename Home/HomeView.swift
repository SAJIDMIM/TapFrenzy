
import SwiftUI

struct HomeView: View {

    @AppStorage("isDarkMode") private var isDarkMode = true
    @State private var animate = false
    @State private var showContent = false

    private var background: Color {
        isDarkMode
        ? Color(red: 0.025, green: 0.035, blue: 0.08)
        : Color(red: 0.94, green: 0.96, blue: 1.0)
    }

    private var foreground: Color {
        isDarkMode ? .white : Color(red: 0.10, green: 0.12, blue: 0.20)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                background.ignoresSafeArea()

                // Ambient neon lighting
                Circle()
                    .fill(Color.blue.opacity(isDarkMode ? 0.22 : 0.10))
                    .frame(width: 280, height: 280)
                    .blur(radius: 100)
                    .offset(x: -150, y: -300)
                    .scaleEffect(animate ? 1.2 : 0.8)

                Circle()
                    .fill(Color.purple.opacity(isDarkMode ? 0.18 : 0.09))
                    .frame(width: 260, height: 260)
                    .blur(radius: 100)
                    .offset(x: 160, y: 250)
                    .scaleEffect(animate ? 0.8 : 1.2)

                VStack(spacing: 0) {
                    header

                    ScrollView(showsIndicators: false) {
                        VStack(alignment: .leading, spacing: 28) {
                            heroSection
                            sectionHeader
                            gameCards
                            bottomSection
                        }
                        .padding(.horizontal, 22)
                        .padding(.top, 30)
                        .padding(.bottom, 30)
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .preferredColorScheme(isDarkMode ? .dark : .light)
            .onAppear {
                withAnimation(
                    .easeInOut(duration: 5)
                    .repeatForever(autoreverses: true)
                ) {
                    animate = true
                }

                withAnimation(.spring().delay(0.2)) {
                    showContent = true
                }
            }
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 12) {

            // YOUR ASSETS LOGO
            Image("TapFrenzy")
                .resizable()
                .scaledToFit()
                .frame(width: 52, height: 52)
                .clipShape(RoundedRectangle(cornerRadius: 13))
                .shadow(
                    color: .cyan.opacity(0.6),
                    radius: isDarkMode ? 14 : 7
                )

            VStack(alignment: .leading, spacing: 3) {
                Text("TAPFRENZY")
                    .font(.system(size: 17, weight: .black))
                    .tracking(2)
                    .foregroundColor(foreground)

                Text("GAMING STUDIO")
                    .font(.system(size: 8, weight: .bold))
                    .tracking(2)
                    .foregroundColor(foreground.opacity(0.5))
            }

            Spacer()

            // Light / Dark mode button
            Button {
                withAnimation(.spring()) {
                    isDarkMode.toggle()
                }
            } label: {
                Image(systemName: isDarkMode ? "sun.max.fill" : "moon.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(isDarkMode ? .yellow : .indigo)
                    .frame(width: 45, height: 45)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())
                    .overlay {
                        Circle()
                            .stroke(foreground.opacity(0.15), lineWidth: 1)
                    }
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 22)
        .padding(.top, 12)
        .padding(.bottom, 12)
    }

    // MARK: - Hero Section

    private var heroSection: some View {
        VStack(alignment: .leading, spacing: 14) {

            HStack(spacing: 7) {
                Circle()
                    .fill(.green)
                    .frame(width: 7, height: 7)

                Text("YOUR GAMING DESTINATION")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(2)
                    .foregroundColor(foreground.opacity(0.5))
            }

            Text("Play beyond\nlimits.")
                .font(.system(size: 43, weight: .black, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: isDarkMode
                        ? [.white, .cyan]
                        : [.black, .blue],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            Text("Choose your challenge and discover\nwhat you are capable of.")
                .font(.system(size: 14))
                .lineSpacing(5)
                .foregroundColor(foreground.opacity(0.6))
        }
        .offset(y: showContent ? 0 : 20)
        .opacity(showContent ? 1 : 0)
    }

    // MARK: - Section Header

    private var sectionHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text("3D CHALLENGE MODE")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(2)
                    .foregroundColor(.cyan)

                Text("Choose your adventure")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(foreground)
            }

            Spacer()

            Text("03 GAMES")
                .font(.system(size: 10, weight: .bold))
                .tracking(1)
                .foregroundColor(foreground.opacity(0.45))
        }
    }

    // MARK: - Game Cards

    private var gameCards: some View {
        VStack(spacing: 22) {

            NavigationLink(destination: ContentView(isDarkMode: isDarkMode)) {
                Neon3DGameCard(
                    title: "Tap Frenzy",
                    subtitle: "Speed. Focus. Reaction.",
                    category: "REFLEX CHALLENGE",
                    icon: "hand.tap.fill",
                    colors: [
                        Color(red: 0.05, green: 0.55, blue: 0.95),
                        Color(red: 0.20, green: 0.25, blue: 0.80)
                    ],
                    isDarkMode: isDarkMode
                )
            }
            .buttonStyle(.plain)

            NavigationLink(destination: LightItUpView(isDarkMode: isDarkMode)) {
                Neon3DGameCard(
                    title: "Light It Up",
                    subtitle: "Think fast. Remember more.",
                    category: "MEMORY CHALLENGE",
                    icon: "lightbulb.max.fill",
                    colors: [
                        Color(red: 0.95, green: 0.45, blue: 0.12),
                        Color(red: 0.85, green: 0.15, blue: 0.35)
                    ],
                    isDarkMode: isDarkMode
                )
            }
            .buttonStyle(.plain)

            NavigationLink(destination: QuizRushView(isDarkMode: isDarkMode)) {
                Neon3DGameCard(
                    title: "Quiz Rush",
                    subtitle: "Test knowledge. Beat the clock.",
                    category: "QUIZ CHALLENGE",
                    icon: "brain.head.profile",
                    colors: [
                        Color(red: 0.55, green: 0.25, blue: 0.95),
                        Color(red: 0.30, green: 0.10, blue: 0.70)
                    ],
                    isDarkMode: isDarkMode
                )
            }
            .buttonStyle(.plain)
        }
        .offset(y: showContent ? 0 : 30)
        .opacity(showContent ? 1 : 0)
    }

    // MARK: - Footer

    private var bottomSection: some View {
        VStack(spacing: 13) {
            Rectangle()
                .fill(foreground.opacity(0.12))
                .frame(height: 1)

            HStack {
                Text("TAPFRENZY GAMING")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(2)

                Spacer()

                Image(systemName: "sparkles")
                    .foregroundColor(.cyan)

                Text("MADE TO PLAY")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1)
            }
            .foregroundColor(foreground.opacity(0.45))
        }
        .padding(.top, 12)
    }
}

// MARK: - 3D Neon Game Card

struct Neon3DGameCard: View {

    let title: String
    let subtitle: String
    let category: String
    let icon: String
    let colors: [Color]
    let isDarkMode: Bool

    @State private var animateGlow = false
    @State private var floatIcon = false

    private var borderColor: Color {
        isDarkMode ? .cyan : colors[0]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            HStack {
                Text(category)
                    .font(.system(size: 9, weight: .heavy))
                    .tracking(2)
                    .foregroundColor(.white.opacity(0.85))

                Spacer()

                Image(systemName: "arrow.up.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 34, height: 34)
                    .background(.white.opacity(0.15))
                    .clipShape(Circle())
            }

            Spacer(minLength: 25)

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(title)
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .foregroundColor(.white)

                    Text(subtitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.8))
                }

                Spacer()

                ZStack {
                    Circle()
                        .fill(.white.opacity(0.13))
                        .frame(width: 76, height: 76)

                    Circle()
                        .stroke(.white.opacity(0.5), lineWidth: 1)
                        .frame(width: 76, height: 76)

                    Image(systemName: icon)
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(.white)
                        .shadow(color: .white.opacity(0.8), radius: 12)
                }
                .offset(y: floatIcon ? -6 : 6)
                .shadow(
                    color: borderColor.opacity(0.8),
                    radius: animateGlow ? 20 : 8
                )
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .frame(height: 180)

        // Card background
        .background {
            RoundedRectangle(cornerRadius: 26)
                .fill(
                    LinearGradient(
                        colors: isDarkMode
                        ? [
                            colors[0].opacity(0.85),
                            colors[1].opacity(0.75)
                        ]
                        : [
                            colors[0],
                            colors[1].opacity(0.9)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }

        // Neon border
        .overlay {
            RoundedRectangle(cornerRadius: 26)
                .stroke(
                    LinearGradient(
                        colors: [
                            borderColor.opacity(animateGlow ? 1 : 0.4),
                            .white.opacity(0.8),
                            borderColor.opacity(animateGlow ? 0.4 : 1)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: isDarkMode ? 2.5 : 1.5
                )
        }

        // 3D bottom layer
        .background(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 26)
                .fill(colors[1].opacity(0.9))
                .offset(y: 7)
        }

        // 3D perspective
        .rotation3DEffect(
            .degrees(animateGlow ? 1.5 : -1.5),
            axis: (x: 1, y: 0, z: 0)
        )

        // Neon shadow
        .shadow(
            color: borderColor.opacity(
                isDarkMode
                ? (animateGlow ? 0.65 : 0.25)
                : (animateGlow ? 0.35 : 0.12)
            ),
            radius: animateGlow ? 24 : 10,
            y: 10
        )

        .onAppear {
            withAnimation(
                .easeInOut(duration: 2.2)
                .repeatForever(autoreverses: true)
            ) {
                animateGlow = true
            }

            withAnimation(
                .easeInOut(duration: 2)
                .repeatForever(autoreverses: true)
            ) {
                floatIcon = true
            }
        }
    }
}

// MARK: - Preview

#Preview {
    HomeView()
}
