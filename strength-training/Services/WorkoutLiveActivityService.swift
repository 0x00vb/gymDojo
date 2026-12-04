//
//  WorkoutLiveActivityService.swift
//  strength-training
//

import ActivityKit
import Foundation

/// Owns the single workout Live Activity. The activity's rest timer is a
/// system-rendered `Text(style: .timer)`, so we only update it when the user
/// changes exercise or logs a set.
@MainActor
final class WorkoutLiveActivityService {
    static let shared = WorkoutLiveActivityService()

    private init() {}

    func startOrUpdate(
        sessionID: UUID,
        dayName: String,
        paletteRaw: Int,
        currentExercise: String,
        nextExercise: String?,
        exerciseIndex: Int,
        totalExercises: Int,
        setNumber: Int,
        restStartedAt: Date
    ) async {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let state = WorkoutLiveActivityAttributes.ContentState(
            currentExercise: currentExercise,
            nextExercise: nextExercise,
            exerciseIndex: exerciseIndex,
            totalExercises: totalExercises,
            setNumber: setNumber,
            restStartedAt: restStartedAt
        )
        let content = ActivityContent(state: state, staleDate: nil)

        if let existing = Activity<WorkoutLiveActivityAttributes>.activities.first(where: {
            $0.attributes.sessionID == sessionID &&
            $0.activityState != .ended &&
            $0.activityState != .dismissed
        }) {
            await existing.update(content)
            return
        }

        // One workout, one activity. Clear anything left over from a previous
        // session before requesting the new one.
        for activity in Activity<WorkoutLiveActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }

        let attributes = WorkoutLiveActivityAttributes(
            sessionID: sessionID,
            dayName: dayName,
            paletteRaw: paletteRaw
        )

        do {
            _ = try Activity.request(attributes: attributes, content: content, pushType: nil)
        } catch {
            // Live Activities are unavailable in restricted environments.
            // The workout itself is unaffected.
        }
    }

    func end() async {
        for activity in Activity<WorkoutLiveActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }
}
