//
//  WorkoutDay.swift
//  strength-training
//
//  A day the user defines (Push, Pull, Upper...) and its ordered exercises.
//  An exercise can sit in several days and keeps one history.
//

import Foundation
import SwiftData

@Model
final class WorkoutDay {
    var id: UUID = UUID()
    var name: String = ""
    var paletteRaw: Int = 0
    var sortOrder: Int = 0

    @Relationship(deleteRule: .cascade, inverse: \DayExercise.day)
    var entries: [DayExercise]?

    @Relationship(deleteRule: .nullify, inverse: \WorkoutSession.day)
    var sessions: [WorkoutSession]?

    init(name: String, palette: DayPalette, sortOrder: Int) {
        self.id = UUID()
        self.name = name
        self.paletteRaw = palette.rawValue
        self.sortOrder = sortOrder
        self.entries = []
    }

    var palette: DayPalette {
        get { DayPalette(rawValue: paletteRaw) ?? .blue }
        set { paletteRaw = newValue.rawValue }
    }

    var style: DayStyle { DayStyle(name: name, palette: palette) }

    var orderedExercises: [Exercise] {
        (entries ?? []).sorted { $0.sortOrder < $1.sortOrder }.compactMap(\.exercise)
    }

    /// Distinct muscle groups in exercise order: "Chest, Shoulders, Triceps".
    var muscleSummary: String {
        var seen = Set<String>()
        return orderedExercises.map(\.muscleGroup)
            .filter { !$0.isEmpty && seen.insert($0).inserted }
            .joined(separator: ", ")
    }

    /// Makes the day hold exactly `exercises`, in that order. Running it twice
    /// with the same list leaves the same entries.
    func setExercises(_ exercises: [Exercise], in context: ModelContext) {
        let existing = Dictionary(
            (entries ?? []).compactMap { entry in entry.exercise.map { ($0.id, entry) } },
            uniquingKeysWith: { first, duplicate in
                context.delete(duplicate)
                return first
            }
        )
        let wanted = Set(exercises.map(\.id))
        for (id, entry) in existing where !wanted.contains(id) {
            context.delete(entry)
        }
        for entry in entries ?? [] where entry.exercise == nil {
            context.delete(entry)
        }
        for (index, exercise) in exercises.enumerated() {
            if let entry = existing[exercise.id] {
                entry.sortOrder = index
            } else {
                let entry = DayExercise(sortOrder: index)
                context.insert(entry)
                entry.exercise = exercise
                entry.day = self
            }
        }
    }
}

@Model
final class DayExercise {
    var id: UUID = UUID()
    var sortOrder: Int = 0
    var day: WorkoutDay?
    var exercise: Exercise?

    init(sortOrder: Int) {
        self.id = UUID()
        self.sortOrder = sortOrder
    }
}

/// What a day badge, chip or calendar cell needs. Sessions whose day was
/// deleted keep rendering from their snapshot.
struct DayStyle: Hashable {
    let name: String
    let palette: DayPalette

    /// One or two letters for the day badge: "Push" → "P", "Upper Body" → "UB".
    var monogram: String {
        let words = name.split(whereSeparator: \.isWhitespace).prefix(2)
        let letters = words.compactMap(\.first).map(String.init).joined()
        return letters.isEmpty ? "·" : letters.uppercased()
    }
}

enum DayPalette: Int, CaseIterable, Codable, Identifiable {
    case rose, blue, violet, green, orange, teal

    var id: Int { rawValue }

    /// The first palette no day uses yet, so new days get a distinct color.
    static func next(after used: [DayPalette]) -> DayPalette {
        allCases.first { !used.contains($0) } ?? allCases[used.count % allCases.count]
    }
}
