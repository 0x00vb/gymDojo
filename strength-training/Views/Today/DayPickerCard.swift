//
//  DayPickerCard.swift
//  strength-training
//

import SwiftUI

/// One of the user's days on the Workout tab. Tap to choose it (the card
/// presses in and takes the day's ink); the pencil opens the day editor.
struct DayPickerCard: View {
    let style: DayStyle
    let detail: String             // "5 exercises · Chest, Shoulders"
    let lastDuration: String?      // "52 min"
    let isSelected: Bool
    let inProgressCount: Int?      // non-nil → suspended-session badge
    let onEdit: () -> Void
    let action: () -> Void

    private let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)

    var body: some View {
        HStack(spacing: 0) {
            Button(action: action) {
                HStack(spacing: 14) {
                    DayChip(style: style, size: .md)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(style.name)
                            .font(.uplift.display(19, weight: .semibold))
                            .kerning(-0.3)
                            .foregroundStyle(Color.uplift.fg)
                        Text(subtitle)
                            .font(.uplift.text(13, weight: .medium))
                            .foregroundStyle(Color.uplift.fgMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.9)
                        if let inProgressCount {
                            Text("\(inProgressCount) in progress")
                                .font(.uplift.text(12, weight: .semibold))
                                .foregroundStyle(style.palette.ink)
                                .padding(.top, 2)
                        }
                    }
                    Spacer(minLength: 8)
                    CheckMark(isOn: isSelected, tint: style.palette.ink)
                }
                .padding(.leading, 14)
                .padding(.vertical, 14)
                .contentShape(Rectangle())
            }
            .buttonStyle(.neuPress)
            .accessibilityLabel(accessibilityText)
            .accessibilityAddTraits(isSelected ? [.isSelected] : [])

            Button(action: onEdit) {
                Image(systemName: "pencil")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.uplift.fgMuted)
                    .frame(width: 52, height: 52)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.neuPress)
            .accessibilityLabel("Edit \(style.name)")
        }
        .background {
            shape.fill(isSelected ? AnyShapeStyle(.neuInset) : AnyShapeStyle(.neuRaised))
        }
        .overlay {
            shape.strokeBorder(style.palette.ink.opacity(isSelected ? 0.7 : 0), lineWidth: 1.5)
        }
        .shadow(color: style.palette.ink.opacity(isSelected ? 0.16 : 0), radius: 16, y: 6)
        .motion(Motion.snappy, value: isSelected)
    }

    private var subtitle: String {
        [detail, lastDuration.map { "\($0) last time" }].compactMap { $0 }.joined(separator: " · ")
    }

    private var accessibilityText: String {
        var parts = [style.name, subtitle]
        if let inProgressCount { parts.append("\(inProgressCount) exercise\(inProgressCount == 1 ? "" : "s") in progress") }
        return parts.joined(separator: ", ")
    }
}

#Preview("DayPickerCard") {
    VStack(spacing: 10) {
        DayPickerCard(style: DayStyle(name: "Push", palette: .rose), detail: "5 exercises · Chest, Shoulders",
                      lastDuration: "47 min", isSelected: true, inProgressCount: nil, onEdit: {}) {}
        DayPickerCard(style: DayStyle(name: "Pull", palette: .blue), detail: "6 exercises · Back, Biceps",
                      lastDuration: nil, isSelected: false, inProgressCount: 3, onEdit: {}) {}
    }
    .padding(20)
    .background(Color.uplift.bgElev)
}
