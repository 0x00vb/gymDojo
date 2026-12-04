//
//  WeightUnit.swift
//  strength-training
//
//  User-facing weight unit. Weights are always stored in pounds; this type
//  converts to/from the unit shown in the UI so changing the preference never
//  rewrites workout history.
//

import SwiftUI

enum WeightUnit: String, CaseIterable, Identifiable {
    case kilograms = "kg"
    case pounds = "lb"

    static let storageKey = "weightUnit"

    var id: String { rawValue }

    /// Short suffix shown next to values ("kg" / "lb").
    var label: String { rawValue }

    /// Full name for settings and accessibility.
    var title: String { self == .kilograms ? "Kilograms" : "Pounds" }
    var spokenName: String { self == .kilograms ? "kilograms" : "pounds" }

    /// Preferred stepper increment in display units.
    var step: Double { self == .kilograms ? 2.5 : 5 }

    /// Multiply a stored pound value by this to get the display value.
    var displayFactor: Double { self == .kilograms ? 0.45359237 : 1 }

    func displayValue(fromLbs lbs: Double) -> Double {
        lbs * displayFactor
    }

    func lbs(fromDisplay value: Double) -> Double {
        value / displayFactor
    }

    /// "225" / "102.5" in the selected unit.
    func format(fromLbs lbs: Double) -> String {
        StepperLogic.format(displayValue(fromLbs: lbs))
    }

    /// Rounded whole number in the selected unit (volumes, 1RM summaries).
    func wholeValue(fromLbs lbs: Double) -> Int {
        Int(displayValue(fromLbs: lbs).rounded())
    }

    /// Snap a stored pound value to the nearest stepper increment in display
    /// units, then convert back. Keeps kg targets on clean 2.5 kg steps.
    func alignedLbs(_ lbs: Double) -> Double {
        let display = displayValue(fromLbs: lbs)
        let snapped = (display / step).rounded() * step
        return self.lbs(fromDisplay: snapped)
    }
}

private struct WeightUnitEnvironmentKey: EnvironmentKey {
    static let defaultValue: WeightUnit = .kilograms
}

extension EnvironmentValues {
    var weightUnit: WeightUnit {
        get { self[WeightUnitEnvironmentKey.self] }
        set { self[WeightUnitEnvironmentKey.self] = newValue }
    }
}
