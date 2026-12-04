//
//  Tokens.swift
//  strength-training
//
//  UpLift v3 "Soft Glass" palette: light and dark pairs.
//

import SwiftUI

extension Color {
    /// Design-token hex initializer: `Color(hex: 0x5AB8F5)`.
    init(hex: UInt32, opacity: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    /// A token that resolves per appearance, so every screen follows the system setting.
    init(light: Color, dark: Color) {
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light) })
    }

    enum uplift {
        // Surfaces. Neumorphism needs cards the same color as the page;
        // depth comes from NeuSurface shadows, not from a lighter fill.
        static let bg = Color(light: Color(hex: 0xE4E8EE), dark: Color(hex: 0x1B1E24))
        static let bgElev = bg
        static let surface1 = bg
        static let surface2 = Color(light: Color(hex: 0xEEF1F5), dark: Color(hex: 0x23272E))   // nested rows
        static let surface3 = Color(light: Color(hex: 0xF4F6F9), dark: Color(hex: 0x2B3038))   // segmented thumb
        static let hairline = Color(light: Color(hex: 0x0B1220, opacity: 0.07), dark: Color(hex: 0xFFFFFF, opacity: 0.06))
        static let hairlineStrong = Color(light: Color(hex: 0x0B1220, opacity: 0.12), dark: Color(hex: 0xFFFFFF, opacity: 0.10))

        // Neumorphic light source sits top-left: highlight up-left, shade down-right.
        // The paired endpoints give every raised/inset surface a barely-there
        // direction change so the depth reads as material, not a flat fill.
        static let neuHighlight = Color(light: Color(hex: 0xFFFFFF, opacity: 0.85), dark: Color(hex: 0xFFFFFF, opacity: 0.055))
        static let neuShade = Color(light: Color(hex: 0x98A5B8, opacity: 0.55), dark: Color(hex: 0x000000, opacity: 0.55))
        static let neuRaisedTop = Color(light: Color(hex: 0xEDF0F5), dark: Color(hex: 0x22262E))
        static let neuRaisedBottom = Color(light: Color(hex: 0xDFE3EA), dark: Color(hex: 0x181B21))
        static let neuInsetTop = Color(light: Color(hex: 0xDCE1E9), dark: Color(hex: 0x15181D))
        static let neuInsetBottom = Color(light: Color(hex: 0xEAEEF3), dark: Color(hex: 0x22262D))

        // Glass chrome: material sits under a tint and a 1px edge highlight.
        static let glassEdge = Color(light: Color(hex: 0xFFFFFF, opacity: 0.72), dark: Color(hex: 0xFFFFFF, opacity: 0.13))
        static let glassTint = Color(light: Color(hex: 0xFFFFFF, opacity: 0.10), dark: Color(hex: 0xFFFFFF, opacity: 0.025))

        // Foreground
        static let fg = Color(light: Color(hex: 0x141821), dark: Color(hex: 0xF2F4F8))
        static let fgMuted = Color(light: Color(hex: 0x141821, opacity: 0.66), dark: Color(hex: 0xEBEBF5, opacity: 0.64))
        static let fgDim = Color(light: Color(hex: 0x141821, opacity: 0.62), dark: Color(hex: 0xEBEBF5, opacity: 0.52))
        static let fgFaint = Color(light: Color(hex: 0x141821, opacity: 0.16), dark: Color(hex: 0xEBEBF5, opacity: 0.14))

        // Primary (ice)
        static let accent = Color(light: Color(hex: 0x1668A8), dark: Color(hex: 0x5AB8F5))
        static let accentSoft = Color(light: Color(hex: 0x1668A8, opacity: 0.12), dark: Color(hex: 0x5AB8F5, opacity: 0.16))
        static let accentDeep = Color(light: Color(hex: 0x0F5488), dark: Color(hex: 0x3D9DDB))
        static let onAccent = Color(light: Color(hex: 0xFFFFFF), dark: Color(hex: 0x001220))

        // Metric identity (weight × reps pairs, app-wide)
        static let weightTint = accent
        static let repsTint = fg

        // Training mode
        static let strength = fg
        static let endurance = Color(light: Color(hex: 0xA6470C), dark: Color(hex: 0xFF8B47))

        // Semantic
        static let up = Color(light: Color(hex: 0x0A6E4C), dark: Color(hex: 0x34D399))
        static let down = Color(light: Color(hex: 0xC42847), dark: Color(hex: 0xFB7185))
        static let flat = Color(light: Color(hex: 0x141821, opacity: 0.5), dark: Color(hex: 0xEBEBF5, opacity: 0.5))
        static let pr = Color(light: Color(hex: 0x8A5100), dark: Color(hex: 0xFFB547))   // trophies, PR badges
        static let prGlow = Color(hex: 0xFFB547)   // washes and halos; `pr` is darkened for text in light mode

        // Apple Health (HK-sourced UI only)
        static let ahGreen = Color(light: Color(hex: 0x16703A), dark: Color(hex: 0x30D158))
        static let ahRed = Color(light: Color(hex: 0xD70F3C), dark: Color(hex: 0xFF375F))
        static let kcalFlame = Color(light: Color(hex: 0x9A5200), dark: Color(hex: 0xFF9F0A))

        // Misc
        static let customBadge = kcalFlame   // library CUSTOM tag
    }
}

extension DayPalette {
    /// Identity color for a day: badges, progress bars, calendar cells.
    var ink: Color {
        switch self {
        case .rose: Color(light: Color(hex: 0xB81F57), dark: Color(hex: 0xFF4D88))
        case .blue: Color(light: Color(hex: 0x1A5FC8), dark: Color(hex: 0x3F9CFF))
        case .violet: Color(light: Color(hex: 0x7A2FC8), dark: Color(hex: 0xB569FF))
        case .green: Color(light: Color(hex: 0x0A6E4C), dark: Color(hex: 0x34D399))
        case .orange: Color(light: Color(hex: 0xA6470C), dark: Color(hex: 0xFF8B47))
        case .teal: Color(light: Color(hex: 0x0B6B78), dark: Color(hex: 0x2DD4BF))
        }
    }

    /// Ink at wash strength, behind badges and tags.
    var wash: Color { ink.opacity(0.14) }
}
