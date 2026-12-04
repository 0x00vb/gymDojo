//
//  FocusTargetLogic.swift
//  strength-training
//
//  Derives the Focus steppers' initial values + target dress from the
//  progression suggestion. `.consistent` dresses the WEIGHT stepper,
//  `.improving` dresses the REPS stepper, everything else is neutral.
//

import Foundation

enum FocusTargetLogic {

    struct Prefill: Equatable {
        let weight: Double            // stored pounds
        let reps: Int
        let weightDeltaLbs: Double?   // proposed increase over last best, in pounds
        let repsDelta: Int?           // proposed rep increase
        let lastBestWeight: Double?   // dress baseline, in pounds

        func weightDeltaText(unit: WeightUnit) -> String? {
            guard let weightDeltaLbs else { return nil }
            return "+\(unit.format(fromLbs: weightDeltaLbs)) \(unit.label)"
        }

        var repsDeltaText: String? {
            repsDelta.map { "+\($0)" }
        }
    }

    /// Derives stepper prefill + target dress. The dress baselines on the LAST
    /// completed session's best set (what the user actually lifted), never the
    /// rolling average — a snapped target that doesn't beat the last session
    /// is not presented as an increase.
    static func prefill(
        suggestion: ProgressionSuggestion?,
        recent: RecentAverage?,
        lastBest: (weight: Double, reps: Int)?
    ) -> Prefill {
        guard let suggestion else {
            return Prefill(weight: recent?.weight ?? 0, reps: recent?.reps ?? 10,
                           weightDeltaLbs: nil, repsDelta: nil, lastBestWeight: lastBest?.weight)
        }

        var weightDeltaLbs: Double?
        var repsDelta: Int?
        if let lastBest {
            switch suggestion.basis {
            case .consistent:
                let delta = suggestion.targetWeight - lastBest.weight
                if delta > 0 { weightDeltaLbs = delta }
            case .improving:
                let delta = suggestion.targetReps - lastBest.reps
                if delta > 0 { repsDelta = delta }
            case .notEnoughData:
                break
            }
        }
        return Prefill(weight: suggestion.targetWeight, reps: suggestion.targetReps,
                       weightDeltaLbs: weightDeltaLbs, repsDelta: repsDelta,
                       lastBestWeight: lastBest?.weight)
    }

    /// Heaviest set of a session — the dress baseline. Mirrors the algorithm's
    /// `bestSet` convention exactly (see ProgressionService): warmups included,
    /// ties broken by first occurrence (`max(by: <)` keeps the running max on
    /// equal weights).
    static func lastBest(from sets: [(weight: Double, reps: Int)]) -> (weight: Double, reps: Int)? {
        sets.max(by: { $0.weight < $1.weight })
    }
}
