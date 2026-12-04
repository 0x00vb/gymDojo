//
//  FormParts.swift
//  strength-training
//
//  The building blocks every editing sheet shares, so they all read alike.
//

import SwiftUI

/// Cancel · title · confirm. Confirm stays disabled until the form is valid,
/// so an invalid save is impossible rather than an error.
struct SheetHeader: View {
    let title: String
    let confirm: String
    let canConfirm: Bool
    let onCancel: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        HStack {
            Button("Cancel", action: onCancel)
                .font(.uplift.text(16, weight: .medium))
                .foregroundStyle(Color.uplift.fgMuted)
            Spacer()
            Text(title)
                .font(.uplift.text(17, weight: .semibold))
                .foregroundStyle(Color.uplift.fg)
            Spacer()
            Button(confirm, action: onConfirm)
                .font(.uplift.text(16, weight: .semibold))
                .foregroundStyle(canConfirm ? Color.uplift.accent : Color.uplift.fgDim)
                .disabled(!canConfirm)
                .motion(Motion.snappy, value: canConfirm)
        }
        .buttonStyle(.neuPress)
        .padding(.horizontal, 20)
        .padding(.top, 22)
        .padding(.bottom, 18)
    }
}

struct FormLabel: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.uplift.text(13, weight: .semibold))
            .foregroundStyle(Color.uplift.fgMuted)
            .padding(.leading, 4)
    }
}

/// Label over an inset well: the well is where a value goes.
struct FormField<Content: View>: View {
    let label: String
    @ViewBuilder let content: Content

    init(_ label: String, @ViewBuilder content: () -> Content) {
        self.label = label
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            FormLabel(label)
            content
                .font(.uplift.text(17, weight: .medium))
                .foregroundStyle(Color.uplift.fg)
                .autocorrectionDisabled()
                .padding(.horizontal, 16)
                .frame(minHeight: 50)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.neuInset))
        }
    }
}

/// Lays children left to right and wraps to new lines.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let rows = arrange(subviews, width: proposal.width ?? .infinity)
        return CGSize(width: proposal.width ?? rows.width, height: rows.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        let rows = arrange(subviews, width: bounds.width)
        for (index, origin) in rows.origins.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y), proposal: .unspecified)
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> (origins: [CGPoint], width: CGFloat, height: CGFloat) {
        var origins: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            origins.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            maxX = max(maxX, x - spacing)
        }
        return (origins, maxX, y + rowHeight)
    }
}
