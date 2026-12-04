//
//  WorkoutLiveActivityAttributes.swift
//  Shared between the app and the Live Activity extension.
//

import ActivityKit
import Foundation

struct WorkoutLiveActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var currentExercise: String
        var nextExercise: String?
        var exerciseIndex: Int
        var totalExercises: Int
        var setNumber: Int
        var restStartedAt: Date
    }

    var sessionID: UUID
    var dayName: String
    var paletteRaw: Int
}
