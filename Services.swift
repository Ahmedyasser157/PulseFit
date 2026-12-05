import Foundation
import SwiftData

struct NutritionTotals {
    var calories = 0.0; var protein = 0.0; var carbs = 0.0; var fat = 0.0; var fiber = 0.0; var sodium = 0.0
    mutating func add(_ food: FoodItem) { calories += food.calories; protein += food.protein; carbs += food.carbs; fat += food.fat; fiber += food.fiber; sodium += food.sodium }
}

enum FoodServiceError: LocalizedError { case notFound, invalidResponse; var errorDescription: String? { switch self { case .notFound: "No matching food found online. Add it manually instead."; case .invalidResponse: "The food service returned an unreadable result." } } }

struct FoodService {
    static func search(_ query: String) async throws -> [(name: String, kcal: Double, protein: Double, carbs: Double, fat: Double, fiber: Double, sodium: Double)] {
        let safe = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let url = URL(string: "https://world.openfoodfacts.org/cgi/search.pl?search_terms=\(safe)&search_simple=1&action=process&json=1&page_size=12")!
        var request = URLRequest(url: url); request.timeoutInterval = 8; request.setValue("PulseFit iOS fitness app", forHTTPHeaderField: "User-Agent")
        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            if let root = try JSONSerialization.jsonObject(with: data) as? [String: Any], let products = root["products"] as? [[String: Any]] {
                let results: [(String, Double, Double, Double, Double, Double, Double)] = products.compactMap { p in
                    guard let name = (p["product_name"] as? String), !name.isEmpty, let kcal = p["nutriments"] as? [String: Any] else { return nil }
                    func value(_ key: String) -> Double { (kcal[key] as? NSNumber)?.doubleValue ?? 0 }
                    return (name, value("energy-kcal_100g"), value("proteins_100g"), value("carbohydrates_100g"), value("fat_100g"), value("fiber_100g"), value("sodium_100g") * 1000)
                }
                if !results.isEmpty { return results }
            }
        } catch { /* Try USDA if Open Food Facts is unreachable. */ }
        // USDA FoodData Central is a second online source. DEMO_KEY is rate-limited; local entry remains available if unavailable.
        let usdaURL = URL(string: "https://api.nal.usda.gov/fdc/v1/foods/search?query=\(safe)&pageSize=12&api_key=DEMO_KEY")!
        var usdaRequest = URLRequest(url: usdaURL); usdaRequest.timeoutInterval = 8
        let (usdaData, _) = try await URLSession.shared.data(for: usdaRequest)
        guard let usda = try JSONSerialization.jsonObject(with: usdaData) as? [String: Any], let items = usda["foods"] as? [[String: Any]] else { throw FoodServiceError.invalidResponse }
        let usdaResults: [(String, Double, Double, Double, Double, Double, Double)] = items.compactMap { item in
            guard let description = item["description"] as? String, let nutrients = item["foodNutrients"] as? [[String: Any]] else { return nil }
            func nutrient(_ names: [String]) -> Double { (nutrients.first { n in names.contains((n["nutrientName"] as? String ?? "").lowercased()) }?["value"] as? NSNumber)?.doubleValue ?? 0 }
            return (description, nutrient(["energy"]), nutrient(["protein"]), nutrient(["carbohydrate, by difference"]), nutrient(["total lipid (fat)"]), nutrient(["fiber, total dietary"]), nutrient(["sodium, na"]))
        }
        if usdaResults.isEmpty { throw FoodServiceError.notFound }; return usdaResults
    }

    static func naturalEntry(_ text: String) -> (name: String, amount: Double, unit: String, meal: String)? {
        let lower = text.lowercased()
        let amountRegex = try? NSRegularExpression(pattern: #"^\s*(\d+(?:\.\d+)?)\s*(g|grams?|oz|ounces?|cups?|servings?)?\s+(.+)$"#)
        let ns = text as NSString
        if let match = amountRegex?.firstMatch(in: text, range: NSRange(location: 0, length: ns.length)), match.numberOfRanges > 3 {
            let amount = Double(ns.substring(with: match.range(at: 1))) ?? 1
            let unit = match.range(at: 2).location == NSNotFound ? "serving" : ns.substring(with: match.range(at: 2))
            let item = ns.substring(with: match.range(at: 3)).trimmingCharacters(in: .whitespaces)
            return (item, amount, unit, guessMeal(lower))
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : (text.trimmingCharacters(in: .whitespaces), 1, "serving", guessMeal(lower))
    }
    private static func guessMeal(_ s: String) -> String { let h = Calendar.current.component(.hour, from: .now); if s.contains("breakfast") || (h < 11 && !s.contains("lunch") && !s.contains("dinner")) { return "Breakfast" }; if s.contains("snack") { return "Snack" }; if s.contains("dinner") || h >= 17 { return "Dinner" }; return "Lunch" }
}

enum BackupService {
    struct Backup: Codable {
        var exportedAt: Date; var foods: [FoodDTO]; var workouts: [WorkoutDTO]; var exercise: [ExerciseDTO]; var body: [BodyDTO]
    }
    struct FoodDTO: Codable { var name: String; var amount: Double; var unit: String; var calories: Double; var protein: Double; var carbs: Double; var fat: Double; var fiber: Double; var sodium: Double; var sugar: Double; var meal: String; var date: Date; var source: String; init(_ x: FoodItem) { name=x.name; amount=x.amount; unit=x.unit; calories=x.calories; protein=x.protein; carbs=x.carbs; fat=x.fat; fiber=x.fiber; sodium=x.sodium; sugar=x.sugar; meal=x.meal; date=x.date; source=x.source } }
    struct WorkoutDTO: Codable { var title: String; var date: Date; var duration: Int; var notes: String; init(_ x: Workout) { title=x.title; date=x.date; duration=x.durationMinutes; notes=x.notes } }
    struct ExerciseDTO: Codable { var name: String; var muscle: String; var sets: Int; var reps: Int; var weight: Double; var rest: Int; var workoutTitle: String?; var workoutDate: Date?; init(_ x: ExerciseEntry) { name=x.name; muscle=x.muscle; sets=x.sets; reps=x.reps; weight=x.weight; rest=x.restSeconds; workoutTitle=x.workout?.title; workoutDate=x.workout?.date } }
    struct BodyDTO: Codable { var date: Date; var weight: Double; var fat: Double; var muscle: Double; var waist: Double; var chest: Double; var hips: Double; init(_ x: BodyEntry) { date=x.date; weight=x.weightKg; fat=x.bodyFatPercent; muscle=x.muscleKg; waist=x.waistCm; chest=x.chestCm; hips=x.hipsCm } }
    static func encode(foods: [FoodItem], workouts: [Workout], exercise: [ExerciseEntry], body: [BodyEntry]) throws -> Data { try JSONEncoder.pretty.encode(Backup(exportedAt: .now, foods: foods.map(FoodDTO.init), workouts: workouts.map(WorkoutDTO.init), exercise: exercise.map(ExerciseDTO.init), body: body.map(BodyDTO.init))) }
    static func importData(_ data: Data, context: ModelContext) throws { let decoder=JSONDecoder(); decoder.dateDecodingStrategy = .iso8601; let b = try decoder.decode(Backup.self, from: data); var workoutMap: [String: Workout] = [:]; for x in b.workouts { let w = Workout(title: x.title, date: x.date, durationMinutes: x.duration, notes: x.notes); context.insert(w); workoutMap["\(x.title)|\(x.date.timeIntervalSince1970)"] = w }; for x in b.foods { context.insert(FoodItem(name:x.name, amount:x.amount, unit:x.unit, calories:x.calories, protein:x.protein, carbs:x.carbs, fat:x.fat, fiber:x.fiber, sodium:x.sodium, sugar:x.sugar, meal:x.meal, date:x.date, source:x.source)) }; for x in b.exercise { let key = "\(x.workoutTitle ?? "")|\(x.workoutDate?.timeIntervalSince1970 ?? 0)"; context.insert(ExerciseEntry(workout:workoutMap[key], name:x.name, muscle:x.muscle, sets:x.sets, reps:x.reps, weight:x.weight, restSeconds:x.rest)) }; for x in b.body { context.insert(BodyEntry(date:x.date, weightKg:x.weight, bodyFatPercent:x.fat, muscleKg:x.muscle, waistCm:x.waist, chestCm:x.chest, hipsCm:x.hips)) }; try context.save() }
    static func csv(foods: [FoodItem]) -> Data { var lines = ["date,meal,food,quantity,unit,calories,protein_g,carbs_g,fat_g,fiber_g,sodium_mg"]; for x in foods { let n = x.name.replacingOccurrences(of: "\"", with: "\"\""); lines.append("\"\(x.date.ISO8601Format())\",\"\(x.meal)\",\"\(n)\",\(x.amount),\"\(x.unit)\",\(x.calories),\(x.protein),\(x.carbs),\(x.fat),\(x.fiber),\(x.sodium)") }; return lines.joined(separator: "\n").data(using: .utf8)! }
}
extension JSONEncoder { static var pretty: JSONEncoder { let e=JSONEncoder(); e.outputFormatting=[.prettyPrinted,.sortedKeys]; e.dateEncodingStrategy = .iso8601; return e } }
