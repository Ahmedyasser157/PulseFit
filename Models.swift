import Foundation
import SwiftData

@Model final class FoodItem {
    var name: String
    var amount: Double
    var unit: String
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var fiber: Double
    var sodium: Double
    var sugar: Double
    var meal: String
    var date: Date
    var source: String
    init(name: String, amount: Double = 1, unit: String = "serving", calories: Double, protein: Double, carbs: Double, fat: Double, fiber: Double = 0, sodium: Double = 0, sugar: Double = 0, meal: String = "Lunch", date: Date = .now, source: String = "Manual") {
        self.name = name; self.amount = amount; self.unit = unit; self.calories = calories; self.protein = protein; self.carbs = carbs; self.fat = fat; self.fiber = fiber; self.sodium = sodium; self.sugar = sugar; self.meal = meal; self.date = date; self.source = source
    }
}

@Model final class Workout {
    var title: String
    var date: Date
    var durationMinutes: Int
    var notes: String
    init(title: String, date: Date = .now, durationMinutes: Int = 45, notes: String = "") { self.title = title; self.date = date; self.durationMinutes = durationMinutes; self.notes = notes }
}

@Model final class ExerciseEntry {
    var workout: Workout?
    var name: String
    var muscle: String
    var sets: Int
    var reps: Int
    var weight: Double
    var restSeconds: Int
    init(workout: Workout? = nil, name: String, muscle: String, sets: Int = 3, reps: Int = 10, weight: Double = 0, restSeconds: Int = 90) { self.workout = workout; self.name = name; self.muscle = muscle; self.sets = sets; self.reps = reps; self.weight = weight; self.restSeconds = restSeconds }
    var volume: Double { Double(sets * reps) * weight }
}

@Model final class BodyEntry {
    var date: Date
    var weightKg: Double
    var bodyFatPercent: Double
    var muscleKg: Double
    var waistCm: Double
    var chestCm: Double
    var hipsCm: Double
    var photoPath: String
    init(date: Date = .now, weightKg: Double, bodyFatPercent: Double = 0, muscleKg: Double = 0, waistCm: Double = 0, chestCm: Double = 0, hipsCm: Double = 0, photoPath: String = "") { self.date = date; self.weightKg = weightKg; self.bodyFatPercent = bodyFatPercent; self.muscleKg = muscleKg; self.waistCm = waistCm; self.chestCm = chestCm; self.hipsCm = hipsCm; self.photoPath = photoPath }
}

@Model final class DailyTarget {
    var dayKey: String
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    init(dayKey: String = "default", calories: Double = 2200, protein: Double = 150, carbs: Double = 230, fat: Double = 70) { self.dayKey = dayKey; self.calories = calories; self.protein = protein; self.carbs = carbs; self.fat = fat }
}

