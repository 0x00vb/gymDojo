//
//  MuscleGroupVolumeChart.swift
//  strength-training
//

import SwiftUI

struct MuscleGroupVolumeChart: View {
    let volumes: [MuscleGroupVolume]
    @Environment(\.weightUnit) private var weightUnit

    private var maxVolume: Double {
        volumes.map(\.volume).max() ?? 0
    }

    var body: some View {
        Group {
            if volumes.isEmpty {
                Text("No volume yet")
                    .font(.uplift.text(13, weight: .medium))
                    .foregroundStyle(Color.uplift.fgDim)
                    .frame(maxWidth: .infinity)
                    .frame(height: 80)
            } else {
                VStack(spacing: 14) {
                    ForEach(volumes) { item in
                        row(for: item)
                    }
                }
            }
        }
        .padding(16)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(.neuRaised)
        }
    }

    private func row(for item: MuscleGroupVolume) -> some View {
        let name = item.muscleGroup.isEmpty ? "Other" : item.muscleGroup
        let value = "\(TodayStats.formatVolume(item.volume, unit: weightUnit)) \(weightUnit.label)"
        return VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .firstTextBaseline) {
                Text(name)
                    .font(.uplift.text(13, weight: .semibold))
                    .foregroundStyle(Color.uplift.fg)
                Spacer()
                Text(value)
                    .font(.uplift.mono(12, weight: .semibold))
                    .foregroundStyle(Color.uplift.fgMuted)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.uplift.fgFaint)
                    Capsule()
                        .fill(
                            LinearGradient(   // design-ok: bar fill encodes volume
                                colors: [Color.uplift.accent.opacity(0.85), Color.uplift.accent],
                                startPoint: .leading, endPoint: .trailing
                            )
                        )
                        .frame(width: max(6, geo.size.width * fraction(for: item)))
                }
            }
            .frame(height: 6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name): \(value)")
    }

    private func fraction(for item: MuscleGroupVolume) -> CGFloat {
        guard maxVolume > 0 else { return 0 }
        return CGFloat(min(1, item.volume / maxVolume))
    }
}
