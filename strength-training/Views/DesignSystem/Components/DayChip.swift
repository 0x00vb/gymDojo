//
//  DayChip.swift
//  strength-training
//

import SwiftUI

/// Day badge: a small weight plate in the day's ink. Identity comes from
/// color plus the name beside it, so two days starting with P never collide.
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
    }

    let style: DayStyle
    var size: Size = .md

    var body: some View {
        let plate = size.px * 0.5
        ZStack {
            RoundedRectangle(cornerRadius: size.px * 0.32, style: .continuous)
                .fill(style.palette.wash)
            Circle()
                .strokeBorder(style.palette.ink, lineWidth: plate * 0.3)
                .frame(width: plate, height: plate)
            Circle()
                .fill(style.palette.ink.opacity(0.35))
                .frame(width: plate * 0.18, height: plate * 0.18)
        }
        .frame(width: size.px, height: size.px)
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
