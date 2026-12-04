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
        let highlight = Color.uplift.neuHighlight
        let shade = Color.uplift.neuShade
        let raised = LinearGradient(
            colors: [Color.uplift.neuRaisedTop, Color.uplift.neuRaisedBottom],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        let inset = LinearGradient(
            colors: [Color.uplift.neuInsetTop, Color.uplift.neuInsetBottom],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        if depth == .inset || environment.neuPressed {
            return AnyShapeStyle(
                inset
                    .shadow(.inner(color: shade, radius: 5, x: 3, y: 3))
                    .shadow(.inner(color: highlight, radius: 5, x: -3, y: -3))
            )
        }
        return AnyShapeStyle(
            raised
                .shadow(.drop(color: shade, radius: 11, x: 6, y: 7))
                .shadow(.drop(color: highlight, radius: 9, x: -5, y: -5))
                .shadow(.inner(color: highlight.opacity(0.5), radius: 0.7, x: 0, y: 0.8))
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

/// A sheet of frosted chrome: material, a tint, a 1px edge, and one soft
/// ambient shadow. Use it for floating panels that sit above content —
/// never for cards that are part of the page.
struct GlassPanel: ViewModifier {
    var cornerRadius: CGFloat = 22

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .background {
                shape
                    .fill(.ultraThinMaterial)
                    .overlay { shape.fill(Color.uplift.glassTint) }
            }
            .overlay { shape.strokeBorder(Color.uplift.glassEdge, lineWidth: 0.7) }
            .shadow(color: Color.uplift.neuShade.opacity(0.38), radius: 20, x: 0, y: 9)
    }
}

extension View {
    func glassPanel(cornerRadius: CGFloat = 22) -> some View {
        modifier(GlassPanel(cornerRadius: cornerRadius))
    }
}

/// The page behind every screen: the base surface plus a single, very soft
/// light source from the top-left and a breath of accent in the top-right.
/// It is what keeps the neumorphic cards from floating on flat grey.
struct AppBackground: View {
    var body: some View {
        ZStack {
            Color.uplift.bgElev
            LinearGradient(
                colors: [Color.white.opacity(0.045), .clear],
                startPoint: .topLeading,
                endPoint: .center
            )
            RadialGradient(
                colors: [Color.uplift.accent.opacity(0.055), .clear],
                center: .topTrailing,
                startRadius: 0,
                endRadius: 420
            )
        }
        .ignoresSafeArea()
    }
}

extension View {
    /// Replace `.background(Color.uplift.bgElev)` on screen roots so the
    /// ambient light source is consistent everywhere.
    func appBackground() -> some View {
        background(AppBackground())
    }
}
