import SwiftUI
import SwiftData
import Charts
import UIKit

struct TrainingView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Workout.date, order: .reverse) private var workouts: [Workout]
    @Query(sort: \ExerciseEntry.name) private var exercises: [ExerciseEntry]
    @State private var showAdd = false
    private var weekWorkouts: [Workout] { workouts.filter { Calendar.current.dateInterval(of: .weekOfYear, for: .now)?.contains($0.date) == true } }
    private var weeklyVolume: Double { exercises.filter { $0.workout.map { Calendar.current.dateInterval(of: .weekOfYear, for: .now)?.contains($0.date) == true } ?? false }.reduce(0) { $0 + $1.volume } }
    var body: some View {
        NavigationStack { ScrollView { VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 12) { stat("Sessions", "\(weekWorkouts.count)", "this week", AppStyle.mint); stat("Volume", "\(Int(weeklyVolume))", "kg lifted", AppStyle.cyan) }
            Card { VStack(alignment: .leading, spacing: 14) { HStack { Text("Weekly activity").font(.headline); Spacer(); Text("\(weekWorkouts.reduce(0) { $0 + $1.durationMinutes }) min").font(.subheadline.bold()).foregroundStyle(AppStyle.orange) }; Chart { ForEach(Array(0..<7), id: \.self) { offset in let day=Calendar.current.date(byAdding: .day, value: offset-6, to: .now)!; let count=weekWorkouts.filter { Calendar.current.isDate($0.date, inSameDayAs: day) }.count; BarMark(x: .value("Day", day, unit: .day), y: .value("Sessions", count)).foregroundStyle(AppStyle.mint.gradient).cornerRadius(5) } }.chartXAxis { AxisMarks(values: .stride(by: .day)) { v in AxisValueLabel(format: .dateTime.weekday(.narrow)) } }.chartYAxis(.hidden).frame(height: 145) } }
            HStack { Text("Workout history").font(.title3.bold()); Spacer(); Button { showAdd=true } label: { Label("New workout", systemImage: "plus").font(.subheadline.bold()) }.tint(AppStyle.mint) }
            if workouts.isEmpty { Card { VStack(spacing: 10) { Image(systemName: "dumbbell.fill").font(.largeTitle).foregroundStyle(AppStyle.mint); Text("Your training starts here").font(.headline); Text("Record exercises, sets, reps and weights.").font(.caption).foregroundStyle(.secondary); Button("Log a workout") { showAdd=true }.buttonStyle(.borderedProminent).tint(AppStyle.mint) }.frame(maxWidth: .infinity) } }
            ForEach(workouts) { workout in let rows=exercises.filter { $0.workout?.persistentModelID == workout.persistentModelID }; WorkoutCard(workout: workout, exercises: rows, delete: { context.delete(workout) }) }
            Card { VStack(alignment: .leading, spacing: 10) { Label("Exercise library", systemImage: "books.vertical.fill").font(.headline); Text("Bench press · Squat · Deadlift · Overhead press · Barbell row · Lat pulldown · Push-up · Romanian deadlift · Lunge · Plank").font(.caption).foregroundStyle(.secondary); Text("Select from the library or enter any custom movement when logging.").font(.caption2).foregroundStyle(.tertiary) } }
        }.padding(20) }.appScreen("Training").toolbar { ToolbarItem(placement: .topBarTrailing) { Button { showAdd=true } label: { Image(systemName: "plus.circle.fill").font(.title2) } } }.sheet(isPresented: $showAdd) { NavigationStack { AddWorkoutView() } } }
    }
    private func stat(_ title: String, _ value: String, _ subtitle: String, _ color: Color) -> some View { Card { VStack(alignment: .leading, spacing: 7) { Text(title).font(.caption).foregroundStyle(.secondary); Text(value).font(.title.bold().monospacedDigit()).foregroundStyle(color); Text(subtitle).font(.caption2).foregroundStyle(.secondary) } }.frame(maxWidth: .infinity) }
}

private struct WorkoutCard: View {
    let workout: Workout; let exercises: [ExerciseEntry]; let delete: () -> Void
    var body: some View { Card { VStack(alignment: .leading, spacing: 12) { HStack { VStack(alignment: .leading, spacing: 3) { Text(workout.title).font(.headline); Text("\(pretty(workout.date)) · \(workout.durationMinutes) min").font(.caption).foregroundStyle(.secondary) }; Spacer(); Menu { Button("Delete workout", role: .destructive, action: delete) } label: { Image(systemName: "ellipsis").foregroundStyle(.secondary) } }; if exercises.isEmpty { Text("No exercises recorded").font(.caption).foregroundStyle(.secondary) }; ForEach(exercises) { x in HStack { VStack(alignment: .leading, spacing: 3) { Text(x.name).font(.subheadline.weight(.medium)); Text("\(x.muscle) · \(x.sets) × \(x.reps) · Rest \(x.restSeconds)s").font(.caption).foregroundStyle(.secondary) }; Spacer(); if x.weight > 0 { Text("\(x.weight, specifier: "%.1f") kg").font(.subheadline.bold()).foregroundStyle(AppStyle.mint) } } } } } }
}

struct AddWorkoutView: View {
    @Environment(\.dismiss) private var dismiss; @Environment(\.modelContext) private var context
    @State private var title = "Strength training"; @State private var minutes = "45"; @State private var notes = ""; @State private var entries: [DraftExercise] = [DraftExercise()]
    private let library = ["Bench press", "Squat", "Deadlift", "Overhead press", "Barbell row", "Lat pulldown", "Push-up", "Romanian deadlift", "Lunge", "Plank"]
    var body: some View {
        Form {
            Section("Workout") { TextField("Workout name", text: $title); TextField("Duration (minutes)", text: $minutes).keyboardType(.numberPad); TextField("Notes", text: $notes, axis: .vertical) }
            Section("Exercises") { ForEach($entries) { $item in VStack(alignment: .leading, spacing: 10) { TextField("Exercise name", text: $item.name); Menu { ForEach(library, id: \.self) { choice in Button(choice) { item.name=choice; item.muscle=classify(choice) } } } label: { Label("Choose from library", systemImage: "list.bullet").font(.caption) }; TextField("Muscle group", text: $item.muscle); HStack { smallField("Sets", $item.sets); smallField("Reps", $item.reps); smallWeight("kg", $item.weight) }; HStack { Text("Rest (sec)"); Spacer(); Stepper("\(item.rest)", value: $item.rest, in: 0...600, step: 15).labelsHidden(); Text("\(item.rest)").monospacedDigit() }; Button(role: .destructive) { entries.removeAll { $0.id == item.id } } label: { Label("Remove exercise", systemImage: "trash") }.font(.caption) }.padding(.vertical, 4) }; Button { entries.append(DraftExercise()) } label: { Label("Add exercise", systemImage: "plus.circle") } }
        }
        .navigationTitle("Log workout").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }; ToolbarItem(placement: .confirmationAction) { Button("Save") { save() }.disabled(title.trimmingCharacters(in: .whitespaces).isEmpty) } }
    }
    private func smallField(_ label: String, _ binding: Binding<Int>) -> some View { TextField(label, value: binding, format: .number).keyboardType(.numberPad).frame(maxWidth: .infinity) }
    private func smallWeight(_ label: String, _ binding: Binding<Double>) -> some View { TextField(label, value: binding, format: .number.precision(.fractionLength(1))).keyboardType(.decimalPad).frame(maxWidth: .infinity) }
    private func save() { let w=Workout(title: title, durationMinutes: Int(minutes) ?? 45, notes: notes); context.insert(w); for x in entries where !x.name.isEmpty { context.insert(ExerciseEntry(workout: w, name: x.name, muscle: x.muscle, sets: x.sets, reps: x.reps, weight: x.weight, restSeconds: x.rest)) }; try? context.save(); UIImpactFeedbackGenerator(style: .medium).impactOccurred(); dismiss() }
    private func classify(_ name: String) -> String { let s=name.lowercased(); if s.contains("squat") || s.contains("lunge") { return "Legs" }; if s.contains("deadlift") { return "Posterior chain" }; if s.contains("row") || s.contains("pulldown") { return "Back" }; if s.contains("press") || s.contains("push") { return "Chest / shoulders" }; if s.contains("plank") { return "Core" }; return "Full body" }
}

private struct DraftExercise: Identifiable { let id=UUID(); var name=""; var muscle="Full body"; var sets=3; var reps=10; var weight=0.0; var rest=90 }
