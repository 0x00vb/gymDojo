//
//  SeedData.swift
//  strength-training
//
//  Created by Daniel Kuhlwein on 2026-02-21.
//

import Foundation
import SwiftData

struct SeedData {
    /// One-time, idempotent display-name corrections for seeded exercises.
    /// Runs on every launch and after every backup restore — existing records
    /// keep their relationships (rename only), and restoring an old backup
    /// re-applies the fix on the spot.
    static func migrateExerciseNames(context: ModelContext) {
        let renames = ["Hip Abduction (Inner)": "Hip Adduction (Inner)"]
        let descriptor = FetchDescriptor<Exercise>()
        guard let all = try? context.fetch(descriptor) else { return }
        var changed = false
        for exercise in all {
            if let newName = renames[exercise.name] {
                exercise.name = newName
                changed = true
            }
        }
        if changed { try? context.save() }
    }

    /// Removes duplicate exercises (same name), keeping the one with the most history.
    /// Records from duplicates are reassigned to the kept exercise before deletion.
    static func deduplicateExercises(context: ModelContext) {
        let exercises = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
        var grouped: [String: [Exercise]] = [:]
        for exercise in exercises {
            let key = exercise.name.lowercased()
            grouped[key, default: []].append(exercise)
        }
        for (_, group) in grouped where group.count > 1 {
            // Keep the exercise with the most records
            let sorted = group.sorted { $0.recordsArray.count > $1.recordsArray.count }
            let keeper = sorted[0]
            for duplicate in sorted.dropFirst() {
                // Reassign any records from the duplicate to the keeper
                for record in duplicate.recordsArray {
                    record.exercise = keeper
                }
                for day in duplicate.days {
                    let list = day.orderedExercises.map { $0.id == duplicate.id ? keeper : $0 }
                    var seen = Set<UUID>()
                    day.setExercises(list.filter { seen.insert($0.id).inserted }, in: context)
                }
                context.delete(duplicate)
            }
        }
        try? context.save()
    }

    /// Two devices can each create "Push" before iCloud merges them. Keep the one
    /// with the most sessions, fold the others' exercises and sessions into it.
    static func deduplicateDays(context: ModelContext) {
        let days = (try? context.fetch(FetchDescriptor<WorkoutDay>(sortBy: [SortDescriptor(\.sortOrder)]))) ?? []
        let groups = Dictionary(grouping: days) { $0.name.lowercased() }
        var changed = false
        for (_, group) in groups where group.count > 1 {
            let sorted = group.sorted { ($0.sessions ?? []).count > ($1.sessions ?? []).count }
            let keeper = sorted[0]
            var exercises = keeper.orderedExercises
            for duplicate in sorted.dropFirst() {
                for exercise in duplicate.orderedExercises where !exercises.contains(where: { $0.id == exercise.id }) {
                    exercises.append(exercise)
                }
                for session in duplicate.sessions ?? [] {
                    session.day = keeper
                }
                context.delete(duplicate)
            }
            keeper.setExercises(exercises, in: context)
            changed = true
        }
        if changed { try? context.save() }
    }

    static func seedIfNeeded(context: ModelContext) {
        let hasSeeded = UserDefaults.standard.bool(forKey: "hasSeededExercises")
        guard !hasSeeded else { return }
        let count = (try? context.fetchCount(FetchDescriptor<Exercise>())) ?? 0
        guard count == 0 else {
            // Data exists (possibly from iCloud sync) — mark as seeded
            UserDefaults.standard.set(true, forKey: "hasSeededExercises")
            return
        }

        let library: [(String, String)] = [
            ("Shoulder Press", "Shoulders"),
            ("Rear Deltoid", "Shoulders"),
            ("Pectoral Fly", "Chest"),
            ("Row", "Back"),
            ("Pulldown", "Back"),
            ("Torso Rotation", "Core"),
            ("Chest Press", "Chest"),
            ("Biceps Curl", "Biceps"),
            ("Triceps Press", "Triceps"),
            ("Leg Curl", "Hamstrings"),
            ("Calf Extension", "Calves"),
            ("Leg Extension", "Quads"),
            ("Glute", "Glutes"),
            ("Back Extension", "Lower Back"),
            ("Hip Abduction (Glute)", "Glutes"),
            ("Hip Adduction (Inner)", "Adductors"),
            ("Seated Leg Press", "Quads"),
            ("Seated Leg Curl", "Hamstrings"),
            ("Abdominal", "Core"),
        ]
        for (index, (name, muscle)) in library.enumerated() {
            context.insert(Exercise(name: name, muscleGroup: muscle, sortOrder: index))
        }
        try? context.save()
        UserDefaults.standard.set(true, forKey: "hasSeededExercises")
    }

    /// First launch: Push / Pull / Legs built from the library by name.
    /// Skipped once any day exists, including days arriving through iCloud.
    static func seedDaysIfNeeded(context: ModelContext) {
        guard !UserDefaults.standard.bool(forKey: "hasSeededDays") else { return }
        defer { UserDefaults.standard.set(true, forKey: "hasSeededDays") }
        // Only a store with no history at all; anything else may be iCloud data still arriving.
        guard ((try? context.fetchCount(FetchDescriptor<WorkoutDay>())) ?? 0) == 0,
              ((try? context.fetchCount(FetchDescriptor<WorkoutSession>())) ?? 0) == 0
        else { return }

        let exercises = (try? context.fetch(FetchDescriptor<Exercise>())) ?? []
        let byName = Dictionary(exercises.map { ($0.name, $0) }, uniquingKeysWith: { first, _ in first })
        let plan: [(String, DayPalette, [String])] = [
            ("Push", .rose, ["Chest Press", "Pectoral Fly", "Shoulder Press", "Triceps Press", "Abdominal"]),
            ("Pull", .blue, ["Pulldown", "Row", "Rear Deltoid", "Biceps Curl", "Back Extension", "Torso Rotation"]),
            ("Legs", .green, ["Seated Leg Press", "Leg Extension", "Leg Curl", "Seated Leg Curl", "Glute",
                              "Hip Abduction (Glute)", "Hip Adduction (Inner)", "Calf Extension"]),
        ]
        for (index, (name, palette, names)) in plan.enumerated() {
            let day = WorkoutDay(name: name, palette: palette, sortOrder: index)
            context.insert(day)
            day.setExercises(names.compactMap { byName[$0] }, in: context)
        }
        try? context.save()
    }
}
