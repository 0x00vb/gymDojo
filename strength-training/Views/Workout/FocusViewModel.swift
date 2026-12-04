//
//  FocusViewModel.swift
//  strength-training
//
//  Per-exercise-visit state for the Focus screen: stepper values, target
//  dress, and the rest-timer anchor. Recreated on each Focus entry.
//

import SwiftUI

@Observable
final class FocusViewModel {
    var weight: Double                       // always stored pounds
    var reps: Double                         // UpliftStepper drives Doubles; log as Int
    private(set) var weightDeltaLbs: Double? // non-nil → weight stepper target dress
    private(set) var repsDelta: Int?         // non-nil → reps stepper target dress
    /// Rest-chip anchor: Focus entry, then reset on every logged set.
    private(set) var restAnchor: Date = .now

    init(prefill: FocusTargetLogic.Prefill, unit: WeightUnit = .pounds) {
        let aligned = unit.alignedLbs(prefill.weight)
        weight = aligned
        reps = Double(prefill.reps)
        weightDeltaLbs = Self.dressedDelta(prefill, alignedWeight: aligned)
        repsDelta = prefill.repsDelta
    }

    /// Any manual +/− clears BOTH target dresses (spec §6.1).
    func userEdited() {
        weightDeltaLbs = nil
        repsDelta = nil
    }

    /// Mode switch re-prefills values and dress from the new mode's suggestion.
    func apply(prefill: FocusTargetLogic.Prefill, unit: WeightUnit = .pounds) {
        let aligned = unit.alignedLbs(prefill.weight)
        weight = aligned
        reps = Double(prefill.reps)
        weightDeltaLbs = Self.dressedDelta(prefill, alignedWeight: aligned)
        repsDelta = prefill.repsDelta
    }

    func weightDeltaText(unit: WeightUnit) -> String? {
        guard let weightDeltaLbs else { return nil }
        return "+\(unit.format(fromLbs: weightDeltaLbs)) \(unit.label)"
    }

    var repsDeltaText: String? {
        repsDelta.map { "+\($0)" }
    }

    private static func dressedDelta(_ prefill: FocusTargetLogic.Prefill, alignedWeight: Double) -> Double? {
        guard prefill.weightDeltaLbs != nil, let lastBest = prefill.lastBestWeight else { return nil }
        let delta = alignedWeight - lastBest
        return delta > 0 ? delta : nil
    }

    func setLogged() {
        restAnchor = .now
    }
}
