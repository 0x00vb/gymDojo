//
//  EffortRatingView.swift
//  strength-training
//
//  Created by Daniel Kuhlwein on 2026-04-11.
//

import SwiftUI

struct EffortRatingView: View {
    var onSave: (Int) -> Void
    var onSkip: () -> Void

    @State private var selectedRating: Int?

    private let barCount = 10
    private let minBarHeight: CGFloat = 40
    private let maxBarHeight: CGFloat = 140
    private let barSpacing: CGFloat = 6

    var body: some View {
        VStack(spacing: 20) {
            // Header buttons
            HStack {
                Button {
                    onSkip()
                } label: {
                    Image(systemName: "xmark")
                        .font(.footnote.bold())
                        .foregroundStyle(.secondary)
                        .frame(width: 30, height: 30)
                        .background(.ultraThinMaterial)
                        .clipShape(Circle())
                }

                Spacer()

                Button {
                    if let rating = selectedRating {
                        onSave(rating)
                    }
                } label: {
                    Image(systemName: "checkmark")
                        .font(.footnote.bold())
                        .foregroundStyle(selectedRating != nil ? Color.uplift.onAccent : Color.uplift.fgDim)
                        .frame(width: 30, height: 30)
                        .background {
                            if selectedRating != nil {
                                Circle().fill(Color.uplift.accent)
                            } else {
                                Circle().fill(.ultraThinMaterial)
                            }
                        }
                        .clipShape(Circle())
                }
                .disabled(selectedRating == nil)
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            Text("How hard did that feel?")
                .font(.uplift.display(22, weight: .bold))
                .kerning(-0.4)
                .foregroundStyle(Color.uplift.fg)

            // Bars
            GeometryReader { geo in
                let totalBarSpacing = barSpacing * CGFloat(barCount - 1)
                let barWidth = (geo.size.width - totalBarSpacing) / CGFloat(barCount)

                HStack(alignment: .bottom, spacing: barSpacing) {
                    ForEach(1...barCount, id: \.self) { index in
                        let height = barHeight(for: index)
                        let isSelected = selectedRating == index

                        RoundedRectangle(cornerRadius: 8)
                            .fill(isSelected ? AnyShapeStyle(EffortScale.color(for: index)) : AnyShapeStyle(.neuInset))
                            .frame(width: barWidth, height: height)
                            .overlay(alignment: .center) {
                                if isSelected {
                                    Capsule()
                                        .fill(.white.opacity(0.9))   // design-ok: marker on a solid effort color
                                        .frame(width: 4, height: min(height * 0.4, 30))
                                }
                            }
                            .shadow(
                                color: isSelected ? EffortScale.color(for: index).opacity(0.35) : .clear,
                                radius: 10, y: 4
                            )
                    }
                }
                .frame(maxHeight: .infinity, alignment: .bottom)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let index = barIndex(at: value.location.x, totalWidth: geo.size.width)
                            if index != selectedRating {
                                withMotion(Motion.snappy) { selectedRating = index }
                                HapticService.stepperTick()
                            }
                        }
                )
            }
            .frame(height: maxBarHeight)
            .padding(.horizontal, 20)
            .motion(Motion.snappy, value: selectedRating)

            // Label
            HStack {
                if let rating = selectedRating {
                    Num(rating, size: 20)
                    Text(EffortScale.label(for: rating))
                        .font(.uplift.text(15, weight: .medium))
                        .foregroundStyle(Color.uplift.fg)
                } else {
                    Text("Slide to choose")
                        .font(.uplift.text(14, weight: .medium))
                        .foregroundStyle(Color.uplift.fgMuted)
                }

                Spacer()
            }
            .padding(.horizontal, 20)

            Spacer(minLength: 0)
        }
        .padding(.bottom, 20)
        .background(Color.uplift.bgElev.opacity(0.88))
        .presentationBackground(.thinMaterial)
        .presentationDetents([.height(420)])
        .presentationCornerRadius(28)
        .interactiveDismissDisabled()
    }

    // MARK: - Bar Geometry

    private func barHeight(for index: Int) -> CGFloat {
        let fraction = CGFloat(index) / CGFloat(barCount)
        return minBarHeight + (maxBarHeight - minBarHeight) * fraction
    }

    private func barIndex(at x: CGFloat, totalWidth: CGFloat) -> Int {
        let fraction = x / totalWidth
        let index = Int(fraction * CGFloat(barCount)) + 1
        return min(max(index, 1), barCount)
    }

}
