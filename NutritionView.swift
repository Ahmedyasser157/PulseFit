import SwiftUI
import SwiftData
import Charts
import UIKit

struct NutritionView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \FoodItem.date, order: .reverse) private var foods: [FoodItem]
    @Query private var targets: [DailyTarget]
    @State private var showAdd = false
    @State private var selectedDate = Date.now
    private var dayFoods: [FoodItem] { foods.filter { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) } }
    private var totals: NutritionTotals { dayFoods.reduce(into: NutritionTotals()) { $0.add($1) } }
    var body: some View {
        NavigationStack {
            ScrollView { VStack(alignment: .leading, spacing: 20) {
                DatePicker("Day", selection: $selectedDate, displayedComponents: .date).datePickerStyle(.compact).tint(AppStyle.mint)
                Card { VStack(alignment: .leading, spacing: 14) { HStack { VStack(alignment: .leading) { Text("Energy consumed").font(.subheadline).foregroundStyle(.secondary); Text("\(Int(totals.calories)) kcal").font(.largeTitle.bold()) }; Spacer(); Text("Goal \(Int(targets.first?.calories ?? 2200))").font(.caption).foregroundStyle(.secondary) }; ProgressView(value: min(totals.calories/(targets.first?.calories ?? 2200),1)).tint(AppStyle.mint); HStack { nutrient("Protein", totals.protein, AppStyle.cyan); Spacer(); nutrient("Carbs", totals.carbs, AppStyle.orange); Spacer(); nutrient("Fat", totals.fat, AppStyle.purple) } } }
                Card { VStack(alignment: .leading, spacing: 10) { Text("Macros breakdown").font(.headline); Chart { BarMark(x: .value("Macro", "Protein"), y: .value("g", totals.protein)).foregroundStyle(AppStyle.cyan); BarMark(x: .value("Macro", "Carbs"), y: .value("g", totals.carbs)).foregroundStyle(AppStyle.orange); BarMark(x: .value("Macro", "Fat"), y: .value("g", totals.fat)).foregroundStyle(AppStyle.purple) }.chartYAxis { AxisMarks(position: .leading) }.frame(height: 130) } }
                HStack { Text("Meals").font(.title3.bold()); Spacer(); Button { showAdd = true } label: { Label("Add food", systemImage: "plus").font(.subheadline.bold()) }.tint(AppStyle.mint) }
                ForEach(["Breakfast", "Lunch", "Dinner", "Snack"], id: \.self) { meal in let rows = dayFoods.filter { $0.meal == meal }; MealSection(meal: meal, foods: rows, delete: { food in context.delete(food) }, add: { showAdd = true }) }
                Card { VStack(alignment: .leading, spacing: 8) { Label("Nutrient details", systemImage: "waveform.path.ecg").font(.headline); nutrientLine("Fiber", totals.fiber, "g", AppStyle.mint); nutrientLine("Sodium", totals.sodium, "mg", AppStyle.cyan) } }
            }.padding(20) }.appScreen("Nutrition")
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Button { showAdd = true } label: { Image(systemName: "plus.circle.fill").font(.title2) } } }
                .sheet(isPresented: $showAdd) { NavigationStack { AddFoodView(initialDate: selectedDate) } }
        }
    }
    private func nutrient(_ name: String, _ amount: Double, _ color: Color) -> some View { VStack(alignment: .leading, spacing: 4) { Text(name).font(.caption).foregroundStyle(.secondary); Text("\(Int(amount))g").font(.headline).foregroundStyle(color) } }
    private func nutrientLine(_ name: String, _ amount: Double, _ unit: String, _ color: Color) -> some View { HStack { Circle().fill(color).frame(width: 7,height: 7); Text(name); Spacer(); Text("\(Int(amount)) \(unit)").foregroundStyle(.secondary) }.font(.subheadline) }
}

private struct MealSection: View {
    let meal: String; let foods: [FoodItem]; let delete: (FoodItem) -> Void; let add: () -> Void
    var body: some View { Card { VStack(alignment: .leading, spacing: 11) { HStack { Image(systemName: icon).foregroundStyle(AppStyle.mint); Text(meal).font(.headline); Spacer(); Text("\(Int(foods.reduce(0) { $0 + $1.calories })) kcal").font(.caption.weight(.semibold)).foregroundStyle(.secondary); Button(action: add) { Image(systemName: "plus.circle").foregroundStyle(AppStyle.mint) } }; if foods.isEmpty { Text("Nothing logged yet").font(.caption).foregroundStyle(.tertiary) }; ForEach(foods) { food in HStack(alignment: .top) { VStack(alignment: .leading, spacing: 3) { Text(food.name).font(.subheadline.weight(.medium)); Text("\(food.amount, specifier: "%.1f") \(food.unit) · P \(Int(food.protein))g · C \(Int(food.carbs))g · F \(Int(food.fat))g").font(.caption).foregroundStyle(.secondary) }; Spacer(); Text("\(Int(food.calories))").font(.subheadline.monospacedDigit()); Button { delete(food) } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary.opacity(0.5)) }.buttonStyle(.plain) } } } } }
    private var icon: String { switch meal { case "Breakfast": "sunrise.fill"; case "Lunch": "sun.max.fill"; case "Dinner": "moon.stars.fill"; default: "carrot.fill" } }
}

struct AddFoodView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(sort: \FoodItem.date, order: .reverse) private var savedFoods: [FoodItem]
    var initialDate = Date.now
    @State private var text = ""; @State private var name = ""; @State private var amount = "1"; @State private var unit = "serving"; @State private var meal = "Lunch"; @State private var calories = ""; @State private var protein = ""; @State private var carbs = ""; @State private var fat = ""; @State private var fiber = ""; @State private var sodium = ""; @State private var date = Date.now
    @State private var results: [(name: String, kcal: Double, protein: Double, carbs: Double, fat: Double, fiber: Double, sodium: Double)] = []; @State private var searching = false; @State private var error: String?; @State private var selectedSource = "Manual"
    private let meals = ["Breakfast", "Lunch", "Dinner", "Snack"]
    var body: some View {
        Form {
            Section("Quick entry") { HStack { TextField("e.g. 150g chicken breast", text: $text).textInputAutocapitalization(.sentences); Button("Parse") { parseText() }.disabled(text.isEmpty) }; HStack { Button { Task { await search() } } label: { Label(searching ? "Searching…" : "Search food database", systemImage: "magnifyingglass") }.disabled(text.isEmpty || searching); Spacer(); Text("Manual entry works offline").font(.caption2).foregroundStyle(.secondary) }; if let error { Text(error).font(.caption).foregroundStyle(.orange) } }
            if !savedFoods.isEmpty { Section("Saved foods · available offline") { ForEach(Array(uniqueSavedFoods.prefix(8))) { food in Button { name=food.name; amount="1"; unit="serving"; meal=food.meal; calories="\(food.calories)"; protein="\(food.protein)"; carbs="\(food.carbs)"; fat="\(food.fat)"; fiber="\(food.fiber)"; sodium="\(food.sodium)"; selectedSource=food.source } label: { HStack { Text(food.name).foregroundStyle(.primary); Spacer(); Text("\(Int(food.calories)) kcal").foregroundStyle(.secondary) } } } } }
            if !results.isEmpty { Section("Online results · per 100 g") { ForEach(results.indices, id: \.self) { i in let item = results[i]; Button { name=item.name; unit="g"; amount="100"; calories="\(Int(item.kcal))"; protein="\(Int(item.protein))"; carbs="\(Int(item.carbs))"; fat="\(Int(item.fat))"; fiber="\(Int(item.fiber))"; sodium="\(Int(item.sodium))"; selectedSource="Online food database" } label: { HStack { VStack(alignment: .leading) { Text(item.name).foregroundStyle(.primary); Text("P \(Int(item.protein)) · C \(Int(item.carbs)) · F \(Int(item.fat)) g").font(.caption).foregroundStyle(.secondary) }; Spacer(); Text("\(Int(item.kcal)) kcal").foregroundStyle(AppStyle.mint) } } } } }
            Section("Food") { TextField("Food name", text: $name); HStack { TextField("Amount", text: $amount).keyboardType(.decimalPad); Picker("Unit", selection: $unit) { ForEach(["serving", "g", "oz", "cup", "piece"], id: \.self) { Text($0) } } }; Picker("Meal", selection: $meal) { ForEach(meals, id: \.self) { Text($0) } }; DatePicker("Date", selection: $date, displayedComponents: [.date, .hourAndMinute]) }
            Section("Nutrition") { NumericField(label: "Calories (kcal)", value: $calories); NumericField(label: "Protein (g)", value: $protein); NumericField(label: "Carbohydrates (g)", value: $carbs); NumericField(label: "Fat (g)", value: $fat); NumericField(label: "Fiber (g)", value: $fiber); NumericField(label: "Sodium (mg)", value: $sodium) }
        }
        .navigationTitle("Add food").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }; ToolbarItem(placement: .confirmationAction) { Button("Save") { save() }.disabled(name.trimmingCharacters(in: .whitespaces).isEmpty) } }
        .onAppear { date=initialDate }
    }
    private func parseText() { guard let parsed=FoodService.naturalEntry(text) else { return }; name=parsed.name; amount="\(parsed.amount)"; unit=parsed.unit; meal=parsed.meal }
    @MainActor private func search() async { searching=true; error=nil; defer { searching=false }; do { results=try await FoodService.search(text) } catch { self.error=error.localizedDescription; parseText() } }
    private var uniqueSavedFoods: [FoodItem] { var seen=Set<String>(); return savedFoods.filter { seen.insert($0.name.lowercased()).inserted } }
    private func save() { let multiplier = unit == "g" ? ((Double(amount) ?? 100)/100) : 1; context.insert(FoodItem(name: name, amount: Double(amount) ?? 1, unit: unit, calories: (Double(calories) ?? 0)*multiplier, protein: (Double(protein) ?? 0)*multiplier, carbs: (Double(carbs) ?? 0)*multiplier, fat: (Double(fat) ?? 0)*multiplier, fiber: (Double(fiber) ?? 0)*multiplier, sodium: (Double(sodium) ?? 0)*multiplier, meal: meal, date: date, source: selectedSource)); try? context.save(); UIImpactFeedbackGenerator(style: .light).impactOccurred(); dismiss() }
}

struct NumericField: View { let label: String; @Binding var value: String; var body: some View { TextField(label, text: $value).keyboardType(.decimalPad) } }
