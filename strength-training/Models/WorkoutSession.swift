//
//  WorkoutSession.swift
//  strength-training
//
//  Created by Daniel Kuhlwein on 2026-02-21.
//

import Foundation
import SwiftData

@Model
final class WorkoutSession {
    var id: UUID = UUID()
    var date: Date = Date.now
    var day: WorkoutDay?
    /// Snapshot of the day at start, so history still reads right after the day is renamed away or deleted.
    var dayName: String = ""
    var dayPaletteRaw: Int = 0
    var notes: String = ""
    var isCompleted: Bool = false
    var healthKitWorkoutUUID: UUID?
    var effortRating: Int?

    @Relationship(deleteRule: .cascade, inverse: \ExerciseRecord.session)
    var exerciseRecords: [ExerciseRecord]?

    var exerciseRecordsArray: [ExerciseRecord] { exerciseRecords ?? [] }

    var style: DayStyle {
        day?.style ?? DayStyle(name: dayName, palette: DayPalette(rawValue: dayPaletteRaw) ?? .blue)
    }

    init(day: WorkoutDay?, date: Date = .now) {
        self.id = UUID()
        self.date = date
        self.day = day
        self.dayName = day?.name ?? ""
        self.dayPaletteRaw = day?.paletteRaw ?? 0
        self.notes = ""
        self.isCompleted = false
        self.exerciseRecords = []
    }
}
