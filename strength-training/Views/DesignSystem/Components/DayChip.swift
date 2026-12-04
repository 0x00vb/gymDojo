//
//  DayChip.swift
//  strength-training
//

import SwiftUI

/// Day badge: the day's monogram in its ink, on its wash.
struct DayChip: View {
    enum Size {
        case sm, md, lg

        var px: CGFloat {
            switch self {
            case .sm: 36
            case .md: 44
            case .lg: 56
            }
        }

        var fontSize: CGFloat {
            switch self {
            case .sm: 14
            case .md: 17
            case .lg: 22
            }
        }
    }

    let style: DayStyle
    var size: Size = .md

    var body: some View {
        Text(style.monogram)
            .font(.uplift.display(size.fontSize, weight: .bold))
            .kerning(-0.3)
            .foregroundStyle(style.palette.ink)
            .frame(width: size.px, height: size.px)
            .background {
                RoundedRectangle(cornerRadius: size.px * 0.32, style: .continuous)
                    .fill(style.palette.wash)
            }
            .accessibilityHidden(true)
    }
}

#Preview("DayChip") {
    HStack(spacing: 16) {
        ForEach(DayPalette.allCases) { palette in
            DayChip(style: DayStyle(name: "Upper Body", palette: palette), size: .md)
        }
    }
    .padding(24)
    .background(Color.uplift.bgElev)
}
