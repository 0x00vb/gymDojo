//
//  PillBottomBar.swift
//  strength-training
//

import SwiftUI

/// Floating bottom action bar on Liquid Glass, so content stays visible as it scrolls under.
/// Place via .safeAreaInset(edge: .bottom) or at the bottom of a ZStack.
/// Children lay out in an HStack(spacing: 8); primary buttons should use
/// 22pt-radius accent fills, secondary buttons transparent backgrounds.
struct PillBottomBar<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        HStack(spacing: 8) { content }
            .padding(8)
            .glassEffect(.regular, in: shape)
            .overlay { shape.strokeBorder(Color.uplift.glassEdge, lineWidth: 0.7) }
            .shadow(color: Color.uplift.neuShade.opacity(0.4), radius: 18, x: 0, y: 8)
            .padding(.horizontal, 12)
    }
}

#Preview("PillBottomBar") {
    VStack {
        Spacer()
        // Rest chip + primary (Focus pattern)
        PillBottomBar {
            HStack(spacing: 6) {
                Image(systemName: "clock.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.uplift.fgMuted)
                Text("2:00")
                    .font(.uplift.mono(14, weight: .semibold))
                    .foregroundStyle(Color.uplift.fg)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)

            Button {} label: {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark").font(.system(size: 16, weight: .semibold))
                    Text("Log set").font(.uplift.text(15, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.uplift.accent, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .foregroundStyle(Color.uplift.onAccent)
            }
            .buttonStyle(.neuPress)
        }

        // Single full-width primary (Exercise List pattern)
        PillBottomBar {
            Button {} label: {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark").font(.system(size: 16, weight: .semibold))
                    Text("Finish workout").font(.uplift.text(15, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.uplift.accent, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                .foregroundStyle(Color.uplift.onAccent)
            }
            .buttonStyle(.neuPress)
        }
        .padding(.top, 12)
    }
    .padding(.bottom, 24)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color.uplift.bgElev)
    .preferredColorScheme(.dark)
}
