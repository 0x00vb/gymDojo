//
//  Motion.swift
//  strength-training
//
//  The only animation curves in the app. Pick by what the user is doing,
//  never by taste per screen:
//  - press:     finger lands on a control (feedback must be instant)
//  - snappy:    a choice changes state in place (select a day, toggle a chip)
//  - smooth:    content enters, leaves or reorders (rows, sections, sheets' content)
//  - celebrate: rare earned moments (a PR, finishing a workout); never on routine actions
//  Under Reduce Motion, movement becomes a short fade.
//

import SwiftUI

enum Motion {
    static let press = Animation.timingCurve(0.23, 1, 0.32, 1, duration: 0.16)
    static let snappy = Animation.spring(duration: 0.3, bounce: 0)
    static let smooth = Animation.spring(duration: 0.42, bounce: 0.06)
    static let reveal = Animation.spring(duration: 0.52, bounce: 0.04)
    static let celebrate = Animation.spring(duration: 0.6, bounce: 0.28)
    static let reduced = Animation.easeOut(duration: 0.18)
}

extension AnyTransition {
    /// Enter: rise 6pt from 97% with a 4pt blur that clears, so it reads as one
    /// object settling rather than two states swapping. Exit is the same, faster.
    static var settle: AnyTransition {
        .asymmetric(
            insertion: .modifier(
                active: SettleModifier(progress: 0),
                identity: SettleModifier(progress: 1)
            ),
            removal: .modifier(
                active: SettleModifier(progress: 0),
                identity: SettleModifier(progress: 1)
            ).animation(.easeOut(duration: 0.16))
        )
    }
}

private struct SettleModifier: ViewModifier {
    let progress: Double

    func body(content: Content) -> some View {
        content
            .opacity(progress)
            .scaleEffect(0.97 + 0.03 * progress)
            .offset(y: 6 * (1 - progress))
            .blur(radius: 4 * (1 - progress))
    }
}

extension View {
    /// `.animation` with a Motion token, swapped for a fade under Reduce Motion.
    func motion<V: Equatable>(_ animation: Animation, value: V) -> some View {
        modifier(MotionModifier(animation: animation, value: value))
    }

    /// `.transition(.settle)`, or a plain fade under Reduce Motion.
    func settleTransition() -> some View {
        modifier(SettleTransitionModifier())
    }

    /// One-time entrance for a screen section. Stagger a handful of sections
    /// by passing 0.04–0.08s steps; never animate every row.
    func reveal(delay: Double = 0) -> some View {
        modifier(RevealModifier(delay: delay))
    }
}

private struct RevealModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false
    let delay: Double

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 10)
            .scaleEffect(shown || reduceMotion ? 1 : 0.988, anchor: .top)
            .onAppear {
                guard !shown else { return }
                withAnimation((reduceMotion ? Motion.reduced : Motion.reveal).delay(reduceMotion ? 0 : delay)) {
                    shown = true
                }
            }
    }
}

private struct MotionModifier<V: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let animation: Animation
    let value: V

    func body(content: Content) -> some View {
        content.animation(reduceMotion ? Motion.reduced : animation, value: value)
    }
}

private struct SettleTransitionModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.transition(reduceMotion ? .opacity : .settle)
    }
}

/// `withAnimation` that honors Reduce Motion.
@MainActor
func withMotion<Result>(_ animation: Animation, _ body: () throws -> Result) rethrows -> Result {
    let reduce = UIAccessibility.isReduceMotionEnabled
    return try withAnimation(reduce ? Motion.reduced : animation, body)
}
