import SwiftUI
import SwiftData
import Charts
import UniformTypeIdentifiers

struct ProgressView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \BodyEntry.date, order: .reverse) private var entries: [BodyEntry]
    @Query(sort: \FoodItem.date, order: .reverse) private var foods: [FoodItem]
    @Query(sort: \Workout.date, order: .reverse) private var workouts: [Workout]
    @Query(sort: \ExerciseEntry.name) private var exercises: [ExerciseEntry]
    @State private var showEntry = false; @State private var showImporter = false; @State private var exportFile: ExportDocument?; @State private var exportType: UTType = .json; @State private var showExporter = false; @State private var status: String?
    var body: some View {
        NavigationStack { ScrollView { VStack(alignment: .leading, spacing: 20) {
            HStack { Text("Body composition").font(.title3.bold()); Spacer(); Button { showEntry=true } label: { Label("Check in", systemImage: "plus").font(.subheadline.bold()) }.tint(AppStyle.mint) }
            if entries.isEmpty { Card { VStack(spacing: 10) { Image(systemName: "scalemass.fill").font(.largeTitle).foregroundStyle(AppStyle.cyan); Text("Build your progress timeline").font(.headline); Text("Add weight, body fat, muscle mass, and measurements.").font(.caption).foregroundStyle(.secondary); Button("Add first check-in") { showEntry=true }.buttonStyle(.borderedProminent).tint(AppStyle.mint) }.frame(maxWidth: .infinity) } }
            else {
                Card { VStack(alignment: .leading, spacing: 12) { HStack { Text("Weight trend").font(.headline); Spacer(); if let latest=entries.first { Text("\(latest.weightKg, specifier: "%.1f") kg").font(.headline).foregroundStyle(AppStyle.cyan) } }; Chart(Array(entries.reversed())) { item in LineMark(x: .value("Date", item.date), y: .value("Weight", item.weightKg)).foregroundStyle(AppStyle.cyan).interpolationMethod(.catmullRom); PointMark(x: .value("Date", item.date), y: .value("Weight", item.weightKg)).foregroundStyle(AppStyle.cyan) }.chartXAxis { AxisMarks(values: .automatic(desiredCount: 4)) }.frame(height: 170) } }
                Card { VStack(alignment: .leading, spacing: 12) { Text("Body fat trend").font(.headline); Chart(Array(entries.reversed().filter { $0.bodyFatPercent > 0 })) { item in AreaMark(x: .value("Date", item.date), y: .value("Percent", item.bodyFatPercent)).foregroundStyle(AppStyle.purple.opacity(0.15).gradient); LineMark(x: .value("Date", item.date), y: .value("Percent", item.bodyFatPercent)).foregroundStyle(AppStyle.purple).interpolationMethod(.catmullRom) }.frame(height: 145) } }
                Card { VStack(alignment: .leading, spacing: 10) { Text("Measurements").font(.headline); ForEach(entries.prefix(8)) { x in VStack(alignment: .leading, spacing: 7) { Text(pretty(x.date)).font(.caption).foregroundStyle(.secondary); HStack { measure("Weight",x.weightKg,"kg"); measure("Fat",x.bodyFatPercent,"%"); measure("Muscle",x.muscleKg,"kg") }; if x.waistCm+x.chestCm+x.hipsCm > 0 { Text("Waist \(x.waistCm, specifier: "%.1f") · Chest \(x.chestCm, specifier: "%.1f") · Hips \(x.hipsCm, specifier: "%.1f") cm").font(.caption2).foregroundStyle(.tertiary) }; Divider() } } } }
            }
            SectionHeading(title: "Your data", action: { showExporter=true }, actionTitle: "Export")
            Card { VStack(alignment: .leading, spacing: 12) { Label("Offline backup & export", systemImage: "externaldrive.fill").font(.headline).foregroundStyle(AppStyle.mint); Text("Your data is stored on this iPhone. Export a JSON backup to restore later or a CSV of your food log for analysis.").font(.caption).foregroundStyle(.secondary); HStack { Button { makeExport(.json) } label: { Label("JSON backup", systemImage: "square.and.arrow.up") }.buttonStyle(.borderedProminent).tint(AppStyle.mint); Button { makeExport(.commaSeparatedText) } label: { Label("Food CSV", systemImage: "tablecells") }.buttonStyle(.bordered) }; Button { showImporter=true } label: { Label("Restore from JSON backup", systemImage: "square.and.arrow.down") }.foregroundStyle(AppStyle.cyan); if let status { Text(status).font(.caption).foregroundStyle(.secondary) } } }
        }.padding(20) }.appScreen("Progress")
            .sheet(isPresented: $showEntry) { NavigationStack { BodyEntryView() } }
            .fileExporter(isPresented: $showExporter, document: exportFile, contentType: exportType, defaultFilename: exportType == .json ? "PulseFit-Backup" : "PulseFit-Food-Log") { result in if case .failure(let e)=result { status=e.localizedDescription } else { status="Export saved successfully." } }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json], allowsMultipleSelection: false) { result in importBackup(result) }
        }
    }
    private func measure(_ title: String, _ value: Double, _ unit: String) -> some View { VStack(alignment: .leading, spacing: 3) { Text(title).font(.caption2).foregroundStyle(.secondary); Text("\(value, specifier: "%.1f") \(unit)").font(.subheadline.bold()) }.frame(maxWidth: .infinity, alignment: .leading) }
    private func makeExport(_ type: UTType) { do { let data: Data; let name: String; if type == .json { data=try BackupService.encode(foods: foods, workouts: workouts, exercise: exercises, body: entries); name="PulseFit-Backup.json" } else { data=BackupService.csv(foods: foods); name="PulseFit-Food-Log.csv" }; exportFile=ExportDocument(data: data, name: name); exportType=type; showExporter=true } catch { status=error.localizedDescription } }
    private func importBackup(_ result: Result<[URL], Error>) { do { guard let url=try result.get().first else { return }; let accessible=url.startAccessingSecurityScopedResource(); defer { if accessible { url.stopAccessingSecurityScopedResource() } }; try BackupService.importData(Data(contentsOf: url), context: context); status="Backup restored. Existing records were kept; imported records were added." } catch { status="Could not restore backup: \(error.localizedDescription)" } }
}

struct ExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json, .commaSeparatedText] }
    var data: Data; var name: String
    init(data: Data, name: String) { self.data=data; self.name=name }
    init(configuration: ReadConfiguration) throws { data=configuration.file.regularFileContents ?? Data(); name="export" }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

struct BodyEntryView: View {
    @Environment(\.dismiss) private var dismiss; @Environment(\.modelContext) private var context
    @State private var date=Date.now; @State private var weight=""; @State private var fat=""; @State private var muscle=""; @State private var waist=""; @State private var chest=""; @State private var hips=""
    var body: some View { Form { Section("Check-in") { DatePicker("Date", selection: $date, displayedComponents: .date); NumericField(label: "Weight (kg)", value: $weight); NumericField(label: "Body fat (%)", value: $fat); NumericField(label: "Muscle mass (kg)", value: $muscle) }; Section("Measurements (cm)") { NumericField(label: "Waist", value: $waist); NumericField(label: "Chest", value: $chest); NumericField(label: "Hips", value: $hips) } }.navigationTitle("Body check-in").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }; ToolbarItem(placement: .confirmationAction) { Button("Save") { save() }.disabled(Double(weight) == nil) } } }
    private func save() { context.insert(BodyEntry(date: date, weightKg: Double(weight) ?? 0, bodyFatPercent: Double(fat) ?? 0, muscleKg: Double(muscle) ?? 0, waistCm: Double(waist) ?? 0, chestCm: Double(chest) ?? 0, hipsCm: Double(hips) ?? 0)); try? context.save(); dismiss() }
}
