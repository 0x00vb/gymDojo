//
//  UpliftTokensTests.swift
//  strength-training-tests
//

import XCTest
import SwiftUI
@testable import strength_training

final class UpliftTokensTests: XCTestCase {

    private func components(
        of color: Color, in style: UIUserInterfaceStyle = .dark
    ) -> (r: CGFloat, g: CGFloat, b: CGFloat, a: CGFloat) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
            .getRed(&r, green: &g, blue: &b, alpha: &a)
        return (r, g, b, a)
    }

    func test_hexInit_parsesRGBChannels() {
        let c = components(of: Color(hex: 0x5AB8F5))   // accent ice
        XCTAssertEqual(c.r, 90 / 255, accuracy: 0.001)
        XCTAssertEqual(c.g, 184 / 255, accuracy: 0.001)
        XCTAssertEqual(c.b, 245 / 255, accuracy: 0.001)
        XCTAssertEqual(c.a, 1.0, accuracy: 0.001)
    }

    func test_hexInit_appliesOpacity() {
        let c = components(of: Color(hex: 0xEBEBF5, opacity: 0.62))   // fgMuted
        XCTAssertEqual(c.a, 0.62, accuracy: 0.001)
    }

    func test_dayTypeInkMapping() {
        let arms = components(of: DayType.arms.upliftInk)
        XCTAssertEqual(arms.r, 255 / 255, accuracy: 0.001)
        XCTAssertEqual(arms.g, 77 / 255, accuracy: 0.001)
        XCTAssertEqual(arms.b, 136 / 255, accuracy: 0.001)
    }

    func test_dayTypeWashMapping_usesInkHueAtWashOpacity() {
        let arms = components(of: DayType.arms.upliftWash)
        XCTAssertEqual(arms.r, 255 / 255, accuracy: 0.001)
        XCTAssertEqual(arms.g, 77 / 255, accuracy: 0.001)
        XCTAssertEqual(arms.b, 136 / 255, accuracy: 0.001)
        XCTAssertEqual(arms.a, 0.14, accuracy: 0.001)
    }

    func test_tokensResolvePerAppearance() {
        let light = components(of: DayType.arms.upliftInk, in: .light)
        XCTAssertEqual(light.r, 0xB8 / 255.0, accuracy: 0.001)
        XCTAssertEqual(light.g, 0x1F / 255.0, accuracy: 0.001)
        XCTAssertEqual(light.b, 0x57 / 255.0, accuracy: 0.001)

        let lightBg = components(of: Color.uplift.bg, in: .light)
        let darkBg = components(of: Color.uplift.bg, in: .dark)
        XCTAssertGreaterThan(lightBg.r, 0.8)
        XCTAssertLessThan(darkBg.r, 0.15)
    }

    func test_cardSurfaceMatchesPage_soDepthComesFromShadowsOnly() {
        for style in [UIUserInterfaceStyle.light, .dark] {
            let page = components(of: Color.uplift.bgElev, in: style)
            let card = components(of: Color.uplift.surface1, in: style)
            XCTAssertEqual(page.r, card.r, accuracy: 0.001)
            XCTAssertEqual(page.g, card.g, accuracy: 0.001)
            XCTAssertEqual(page.b, card.b, accuracy: 0.001)
        }
    }
}
