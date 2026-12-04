//
//  WorkoutLiveActivityWidget.swift
//  UpLift Live Activity extension
//

import ActivityKit
import SwiftUI
import WidgetKit

struct WorkoutLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutLiveActivityAttributes.self) { context in
            LockScreenLiveActivityView(context: context)
                .activityBackgroundTint(Color(red: 0.07, green: 0.08, blue: 0.10))
                .activitySystemActionForegroundColor(.white)
                .widgetURL(URL(string: "uplift://workout"))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(context.attributes.dayName, systemImage: "dumbbell.fill")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(context.attributes.accent)
                        .lineLimit(1)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(context.state.exerciseIndex) of \(context.state.totalExercises)")
                        .font(.caption2.monospacedDigit().weight(.semibold))
                        .foregroundStyle(.white.opacity(0.62))
                }

                DynamicIslandExpandedRegion(.center) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(context.state.currentExercise)
                            .font(.headline)
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                        Text(nextLine(for: context.state))
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.62))
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("Rest")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.62))
                        Spacer(minLength: 8)
                        restTimer(context.state.restStartedAt)
                            .font(.system(.title3, design: .rounded).monospacedDigit().weight(.bold))
                            .foregroundStyle(context.attributes.accent)
                    }
                }
            } compactLeading: {
                Image(systemName: "dumbbell.fill")
                    .foregroundStyle(context.attributes.accent)
            } compactTrailing: {
                restTimer(context.state.restStartedAt)
                    .font(.caption2.monospacedDigit().weight(.semibold))
                    .foregroundStyle(context.attributes.accent)
            } minimal: {
                Image(systemName: "dumbbell.fill")
                    .foregroundStyle(context.attributes.accent)
            }
            .keylineTint(context.attributes.accent)
        }
    }
}

// MARK: - Lock Screen

private struct LockScreenLiveActivityView: View {
    let context: ActivityViewContext<WorkoutLiveActivityAttributes>

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(context.attributes.accent)
                        .frame(width: 6, height: 6)
                    Text(context.attributes.dayName.uppercased())
                        .font(.caption2.weight(.semibold))
                        .kerning(0.8)
                        .foregroundStyle(.white.opacity(0.62))
                        .lineLimit(1)
                }

                Text(context.state.currentExercise)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)

                Text(nextLine(for: context.state))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.62))
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 4) {
                Text("REST")
                    .font(.caption2.weight(.semibold))
                    .kerning(0.8)
                    .foregroundStyle(.white.opacity(0.62))
                restTimer(context.state.restStartedAt)
                    .font(.system(size: 27, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(context.attributes.accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text("\(context.state.exerciseIndex) of \(context.state.totalExercises)")
                    .font(.caption2.monospacedDigit().weight(.semibold))
                    .foregroundStyle(.white.opacity(0.62))
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
    }

    private var accessibilityLabel: String {
        var label = "\(context.attributes.dayName), \(context.state.currentExercise). "
        label += "Exercise \(context.state.exerciseIndex) of \(context.state.totalExercises). "
        if let next = context.state.nextExercise {
            label += "Next, \(next)."
        } else {
            label += "Last exercise."
        }
        return label
    }
}

// MARK: - Shared helpers

private func nextLine(for state: WorkoutLiveActivityAttributes.ContentState) -> String {
    if let next = state.nextExercise, !next.isEmpty {
        return "Next · \(next)"
    }
    return "Last exercise"
}

/// System-rendered timer text. The interval form keeps seconds visible in a
/// Live Activity instead of collapsing to “less than a minute.”
private func restTimer(_ startedAt: Date) -> Text {
    Text(timerInterval: startedAt...startedAt.addingTimeInterval(8 * 60 * 60), countsDown: false)
}

private extension WorkoutLiveActivityAttributes {
    /// Matches the app's dark-mode day inks so the activity belongs to the
    /// same workout color language.
    var accent: Color {
        switch paletteRaw {
        case 0: Color(red: 1.00, green: 0.30, blue: 0.53)   // rose
        case 2: Color(red: 0.71, green: 0.41, blue: 1.00)   // violet
        case 3: Color(red: 0.20, green: 0.83, blue: 0.60)   // green
        case 4: Color(red: 1.00, green: 0.55, blue: 0.28)   // orange
        case 5: Color(red: 0.18, green: 0.83, blue: 0.75)   // teal
        default: Color(red: 0.25, green: 0.61, blue: 1.00)  // blue
        }
    }
}

#Preview("Lock Screen", as: .content, using: WorkoutLiveActivityAttributes(
    sessionID: UUID(),
    dayName: "Push",
    paletteRaw: 0
)) {
    WorkoutLiveActivityWidget()
} contentStates: {
    WorkoutLiveActivityAttributes.ContentState(
        currentExercise: "Shoulder Press",
        nextExercise: "Rear Deltoid",
        exerciseIndex: 2,
        totalExercises: 6,
        setNumber: 2,
        restStartedAt: .now
    )
}
