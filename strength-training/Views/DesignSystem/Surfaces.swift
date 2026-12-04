//
//  Surfaces.swift
//  strength-training
//
//  Surface grammar for the Soft Glass design:
//  - raised (.neuRaised): cards and anything you can press
//  - inset  (.neuInset):  wells that hold a value you edit (search, steppers, segmented tracks)
//  - glass  (.glassEffect): chrome that floats over scrolling content
//  A raised surface inside a pressed `.neuPress` button renders inset, so the
//  control visibly sinks under the finger.
//

import SwiftUI

extension EnvironmentValues {
    @Entry var neuPressed: Bool = false
}

struct NeuSurface: ShapeStyle {
    enum Depth { case raised, inset }
    let depth: Depth

    func resolve(in environment: EnvironmentValues) -> some ShapeStyle {
        let base = Color.uplift.surface1
        let highlight = Color.uplift.neuHighlight
        let shade = Color.uplift.neuShade
        if depth == .inset || environment.neuPressed {
            return AnyShapeStyle(
                base
                    .shadow(.inner(color: shade, radius: 4, x: 3, y: 3))
                    .shadow(.inner(color: highlight, radius: 4, x: -3, y: -3))
            )
        }
        return AnyShapeStyle(
            base
                .shadow(.drop(color: shade, radius: 9, x: 5, y: 5))
                .shadow(.drop(color: highlight, radius: 9, x: -5, y: -5))
        )
    }
}

extension ShapeStyle where Self == NeuSurface {
    static var neuRaised: NeuSurface { NeuSurface(depth: .raised) }
    static var neuInset: NeuSurface { NeuSurface(depth: .inset) }
}

/// Touch-down feedback for every custom control: a 0.97 press plus the
/// raised→inset sink. Under Reduce Motion the scale becomes a dim.
struct NeuPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .environment(\.neuPressed, pressed)
            .scaleEffect(pressed && !reduceMotion ? 0.97 : 1)
            .opacity(pressed && reduceMotion ? 0.8 : 1)
            .animation(Motion.press, value: pressed)   // design-ok: press scale already swaps for a dim under Reduce Motion
    }
}

extension ButtonStyle where Self == NeuPressStyle {
    static var neuPress: NeuPressStyle { NeuPressStyle() }
}
