import SwiftUI
import SwiftData
import Charts

struct DashboardView: View {
    @Query(sort: \FoodItem.date, order: .reverse) private var foods: [FoodItem]
    @Query(sort: \Workout.date, order: .reverse) private var workouts: [Workout]
    @Query(sort: \ExerciseEntry.name) private var exercises: [ExerciseEntry]
    @Query(sort: \BodyEntry.date, order: .reverse) private var bodyEntries: [BodyEntry]
    @Query private var targets: [DailyTarget]
    @State private var showFood = false
    @State private var showWorkout = false
    private var todayFoods: [FoodItem] { foods.filter { Calendar.current.isDateInToday($0.date) } }
    private var totals: NutritionTotals { todayFoods.reduce(into: NutritionTotals()) { $0.add($1) } }
    private var target: DailyTarget { targets.first ?? DailyTarget() }
    private var todayWorkout: Workout? { workouts.first { Calendar.current.isDateInToday($0.date) } }
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    HStack { VStack(alignment: .leading, spacing: 4) { Text(Date.now.formatted(.dateTime.weekday(.wide).month(.wide).day())).font(.subheadline).foregroundStyle(.secondary); Text("Ready for today?").font(.largeTitle.bold()) }; Spacer(); Image(systemName: "figure.run.circle.fill").font(.system(size: 42)).foregroundStyle(AppStyle.mint) }
                    calorieCard
                    macroRow
                    SectionHeading(title: "Today's meals", action: { showFood = true }, actionTitle: "+ Add food")
                    if todayFoods.isEmpty { Card { HStack { Image(systemName: "fork.knife.circle.fill").font(.largeTitle).foregroundStyle(AppStyle.mint); VStack(alignment: .leading) { Text("Start with your first meal").font(.headline); Text("Log a meal to see your daily nutrition.").font(.caption).foregroundStyle(.secondary) }; Spacer(); Button { showFood = true } label: { Image(systemName: "plus.circle.fill").font(.title).foregroundStyle(AppStyle.mint) } } } }
                    else { ForEach(["Breakfast", "Lunch", "Dinner", "Snack"], id: \.self) { meal in let items = todayFoods.filter { $0.meal == meal }; if !items.isEmpty { mealGroup(meal, items) } } }
                    SectionHeading(title: "Today's movement", action: { showWorkout = true }, actionTitle: todayWorkout == nil ? "+ Log workout" : "Add workout")
                    if let w = todayWorkout { Card { HStack { Image(systemName: "dumbbell.fill").font(.title2).foregroundStyle(AppStyle.orange).frame(width: 46,height: 46).background(AppStyle.orange.opacity(0.14), in: RoundedRectangle(cornerRadius: 14)); VStack(alignment: .leading) { Text(w.title).font(.headline); Text("\(w.durationMinutes) min · \(exercises.filter { $0.workout?.persistentModelID == w.persistentModelID }.count) exercises").font(.caption).foregroundStyle(.secondary) }; Spacer(); Image(systemName: "checkmark.circle.fill").foregroundStyle(AppStyle.mint) } } }
                    else { Button { showWorkout = true } label: { Card { Label("Log a workout", systemImage: "plus").font(.headline).foregroundStyle(AppStyle.mint).frame(maxWidth: .infinity) } }.buttonStyle(.plain) }
                    if let latest = bodyEntries.first { SectionHeading(title: "Your latest check-in", action: { }) ; Card { HStack { metric("Weight", latest.weightKg, "kg", AppStyle.cyan); Spacer(); metric("Body fat", latest.bodyFatPercent, "%", AppStyle.purple); Spacer(); metric("Muscle", latest.muscleKg, "kg", AppStyle.mint) } } }
                }.padding(20)
            }.appScreen("Today").toolbar(.hidden, for: .navigationBar)
                .sheet(isPresented: $showFood) { NavigationStack { AddFoodView() } }
                .sheet(isPresented: $showWorkout) { NavigationStack { AddWorkoutView() } }
        }
    }
    private var calorieCard: some View {
        Card {
            HStack(spacing: 20) {
                ZStack { Circle().stroke(.white.opacity(0.09), lineWidth: 12); Circle().trim(from: 0, to: min(totals.calories / max(target.calories, 1), 1)).stroke(AppStyle.mint, style: StrokeStyle(lineWidth: 12, lineCap: .round)).rotationEffect(.degrees(-90)); VStack(spacing: 2) { Text("\(Int(totals.calories))").font(.title2.bold().monospacedDigit()); Text("kcal").font(.caption2).foregroundStyle(.secondary) } }.frame(width: 118, height: 118)
                VStack(alignment: .leading, spacing: 10) { Text("Daily energy").font(.headline); Text("\(Int(max(target.calories-totals.calories, 0)))").font(.system(size: 34, weight: .bold, design: .rounded)).foregroundStyle(AppStyle.mint); Text("calories remaining").font(.caption).foregroundStyle(.secondary); HStack { Label("Goal", systemImage: "target"); Spacer(); Text("\(Int(target.calories)) kcal") }.font(.caption).foregroundStyle(.secondary) }
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    private var macroRow: some View { HStack(spacing: 10) { MacroTile(title: "Protein", value: totals.protein, goal: target.protein, tint: AppStyle.cyan); MacroTile(title: "Carbs", value: totals.carbs, goal: target.carbs, tint: AppStyle.orange); MacroTile(title: "Fat", value: totals.fat, goal: target.fat, tint: AppStyle.purple) } }
    private func mealGroup(_ meal: String, _ items: [FoodItem]) -> some View { Card { VStack(alignment: .leading, spacing: 12) { HStack { Text(meal).font(.headline); Spacer(); Text("\(Int(items.reduce(0) { $0 + $1.calories })) kcal").font(.subheadline.weight(.semibold)).foregroundStyle(AppStyle.mint) }; ForEach(items) { food in HStack { Text(food.name).lineLimit(1); Spacer(); Text("\(Int(food.calories)) kcal").foregroundStyle(.secondary) }.font(.subheadline) } } } }
    private func metric(_ title: String, _ value: Double, _ unit: String, _ color: Color) -> some View { VStack(alignment: .leading, spacing: 5) { Text(title).font(.caption).foregroundStyle(.secondary); Text("\(value, specifier: "%.1f") \(unit)").font(.headline).foregroundStyle(color) } }
}

struct MacroTile: View {
    let title: String; let value: Double; let goal: Double; let tint: Color
    var body: some View { Card { VStack(alignment: .leading, spacing: 7) { Circle().fill(tint).frame(width: 7,height: 7); Text(title).font(.caption).foregroundStyle(.secondary); Text("\(Int(value))g").font(.title3.bold().monospacedDigit()); ProgressView(value: min(value/max(goal,1),1)).tint(tint); Text("of \(Int(goal))g").font(.caption2).foregroundStyle(.secondary) } }.frame(maxWidth: .infinity) }
}
