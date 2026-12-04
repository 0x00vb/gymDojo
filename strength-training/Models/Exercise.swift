//
//  Exercise.swift
//  strength-training
//
//  Created by Daniel Kuhlwein on 2026-02-21.
//

import Foundation
import SwiftData

@Model
final class Exercise {
    var id: UUID = UUID()
    var name: String = ""
    var muscleGroup: String = ""
    var sortOrder: Int = 0
    var isCustom: Bool = false
    var notes: String = ""

    @Relationship(deleteRule: .cascade, inverse: \ExerciseRecord.exercise)
    var records: [ExerciseRecord]?

    var recordsArray: [ExerciseRecord] { records ?? [] }

    @Relationship(deleteRule: .cascade, inverse: \DayExercise.exercise)
    var dayEntries: [DayExercise]?

    var days: [WorkoutDay] {
        (dayEntries ?? []).compactMap(\.day).sorted { $0.sortOrder < $1.sortOrder }
    }

    init(
        name: String,
        muscleGroup: String = "",
        sortOrder: Int = 0,
        isCustom: Bool = false
    ) {
        self.id = UUID()
        self.name = name
        self.muscleGroup = muscleGroup
        self.sortOrder = sortOrder
        self.isCustom = isCustom
        self.notes = ""
        self.records = []
        self.dayEntries = []
    }
}
