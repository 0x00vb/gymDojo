//
//  SectionHeader.swift
//  strength-training
//

import SwiftUI

/// Uppercase eyebrow section header with an optional trailing view.
struct SectionHeader<Trailing: View>: View {
    let title: String
    @ViewBuilder var trailing: Trailing

    init(_ title: String, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title.uppercased())
                .font(.uplift.text(11, weight: .semibold))
                .kerning(0.8)
                .foregroundStyle(Color.uplift.fgDim)
            Spacer()
            trailing
        }
        .padding(.horizontal, 4)
        .padding(.top, 22)
        .padding(.bottom, 8)
    }
}

extension SectionHeader where Trailing == EmptyView {
    init(_ title: String) {
        self.init(title) { EmptyView() }
    }
}

#Preview("SectionHeader") {
    VStack(spacing: 0) {
        SectionHeader("This week")
        SectionHeader("Recent sessions") {
            Text("March")
                .font(.uplift.text(13, weight: .medium))
                .foregroundStyle(Color.uplift.accent)
        }
    }
    .padding(.horizontal, 20)
    .background(Color.uplift.bgElev)
    .preferredColorScheme(.dark)
}
