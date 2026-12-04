//
//  TodayViewModel.swift
//  strength-training
//

import SwiftUI

@Observable
final class TodayViewModel {
    var selectedDayID: UUID?

    /// "47 min" per day, from its most recent completed session that has a
    /// HealthKit workout. Missing key → no duration suffix.
    private(set) var lastDurations: [UUID: String] = [:]

    /// Re-sync selection every time Today appears.
    /// Priority: suspended session's day → most recent session's day → first day.
    func syncSelection(days: [WorkoutDay], suspended: WorkoutSession?, mostRecent: WorkoutSession?) {
        let ids = Set(days.map(\.id))
        let candidates = [suspended?.day?.id, mostRecent?.day?.id, days.first?.id]
        selectedDayID = candidates.compactMap { $0 }.first { ids.contains($0) }
    }

    /// After days are added, removed or reordered: keep the user's pick if it still exists.
    func keepSelection(days: [WorkoutDay]) {
        if let id = selectedDayID, days.contains(where: { $0.id == id }) { return }
        selectedDayID = days.first?.id
    }

    /// Fetch the duration string for each day's most recent HK-backed session.
    /// `sessions` must be completed sessions sorted newest-first.
    func fetchLastDurations(days: [WorkoutDay], sessions: [WorkoutSession], healthKitService: HealthKitWorkoutService) async {
        for day in days {
            guard let session = sessions.first(where: { $0.day?.id == day.id && $0.healthKitWorkoutUUID != nil }),
                  let uuid = session.healthKitWorkoutUUID
            else { continue }
            if let stats = await healthKitService.fetchWorkoutStats(for: uuid) {
                let minutes = max(1, Int((stats.duration / 60).rounded()))
                lastDurations[day.id] = "\(minutes) min"
            }
        }
    }
}
