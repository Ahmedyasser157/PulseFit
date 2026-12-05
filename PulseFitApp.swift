import SwiftUI
import SwiftData

@main
struct PulseFitApp: App {
    var body: some Scene {
        WindowGroup { RootView().preferredColorScheme(.dark) }
            .modelContainer(for: [FoodItem.self, Workout.self, ExerciseEntry.self, BodyEntry.self, DailyTarget.self])
    }
}

enum AppStyle {
    static let background = Color(red: 0.035, green: 0.055, blue: 0.075)
    static let card = Color(red: 0.075, green: 0.10, blue: 0.12)
    static let mint = Color(red: 0.55, green: 0.95, blue: 0.69)
    static let cyan = Color(red: 0.31, green: 0.79, blue: 0.95)
    static let orange = Color(red: 1.0, green: 0.65, blue: 0.36)
    static let purple = Color(red: 0.69, green: 0.58, blue: 1.0)
}

enum MainTab: String, CaseIterable, Identifiable {
    case home = "Today", nutrition = "Nutrition", training = "Training", insights = "AI Insights", progress = "Progress"
    var id: String { rawValue }
    var icon: String { switch self { case .home: "square.grid.2x2.fill"; case .nutrition: "leaf.fill"; case .training: "dumbbell.fill"; case .insights: "sparkles"; case .progress: "chart.xyaxis.line" } }
}

struct RootView: View {
    @State private var selection: MainTab = .home
    var body: some View {
        TabView(selection: $selection) {
            DashboardView().tabItem { Label("Today", systemImage: MainTab.home.icon) }.tag(MainTab.home)
            NutritionView().tabItem { Label("Nutrition", systemImage: MainTab.nutrition.icon) }.tag(MainTab.nutrition)
            TrainingView().tabItem { Label("Training", systemImage: MainTab.training.icon) }.tag(MainTab.training)
            InsightsView().tabItem { Label("Insights", systemImage: MainTab.insights.icon) }.tag(MainTab.insights)
            ProgressView().tabItem { Label("Progress", systemImage: MainTab.progress.icon) }.tag(MainTab.progress)
        }
        .tint(AppStyle.mint).background(AppStyle.background)
    }
}

struct Screen: ViewModifier {
    let title: String
    func body(content: Content) -> some View {
        content.background(AppStyle.background.ignoresSafeArea()).navigationTitle(title).navigationBarTitleDisplayMode(.large)
    }
}
extension View { func appScreen(_ title: String) -> some View { modifier(Screen(title: title)) } }

struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View { content.padding(16).background(AppStyle.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous)) }
}

struct SectionHeading: View {
    let title: String
    var action: (() -> Void)? = nil
    var actionTitle = "See all"
    var body: some View {
        HStack { Text(title).font(.title3.bold()); Spacer(); if let action { Button(actionTitle, action: action).font(.subheadline.weight(.semibold)).tint(AppStyle.mint) } }
    }
}

func dayBounds(_ date: Date = .now) -> (Date, Date) { let start = Calendar.current.startOfDay(for: date); return (start, Calendar.current.date(byAdding: .day, value: 1, to: start)!) }
func pretty(_ date: Date, _ format: String = "EEE, MMM d") -> String { DateFormatter.make(format).string(from: date) }
extension DateFormatter { static func make(_ format: String) -> DateFormatter { let f = DateFormatter(); f.dateFormat = format; return f } }

