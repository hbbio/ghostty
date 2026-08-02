import AppKit
import Testing
@testable import Ghostty

@Suite
struct TerminalTabColorTests {
    @Test
    func paletteContainsSixteenUniqueColors() {
        let colors = TerminalTabColor.allCases.filter { $0 != .none }
        let menuColors = TabColorMenuView.paletteRows.flatMap { $0 }

        #expect(colors.count == 16)
        #expect(menuColors.count == 16)
        #expect(Set(menuColors) == Set(colors))
    }

    @Test
    func backgroundsContrastWithActualThemeForegrounds() throws {
        let themes: [(name: String, background: NSColor, foreground: NSColor)] = [
            ("Light", .white, .black),
            ("Dark", .black, .white),
            (
                "Sequoia Monochrome Dark",
                try #require(NSColor(hex: "0F1014")),
                try #require(NSColor(hex: "868690"))
            ),
            (
                "Muted Light",
                try #require(NSColor(hex: "F4F0E8")),
                try #require(NSColor(hex: "6A385B"))
            ),
        ]

        for theme in themes {
            for color in TerminalTabColor.allCases where color != .none {
                let background = try #require(color.backgroundColor(
                    for: theme.background,
                    foreground: theme.foreground
                ))
                let renderedBackground = try ghosttyRGB8Color(background)
                let ratio = contrastRatio(renderedBackground, theme.foreground)
                #expect(
                    ratio >= 4.5,
                    "\(color.localizedName) must remain readable with \(theme.name); ratio: \(ratio)"
                )
            }
        }
    }

    /// Round-trip through the exact RGB8 representation passed to
    /// `ghostty_surface_set_background_color` by `TerminalController`.
    private func ghosttyRGB8Color(_ color: NSColor) throws -> NSColor {
        let color = try #require(color.usingColorSpace(.sRGB))
        let red = UInt8((color.redComponent * 255).rounded())
        let green = UInt8((color.greenComponent * 255).rounded())
        let blue = UInt8((color.blueComponent * 255).rounded())
        return NSColor(
            srgbRed: CGFloat(red) / 255,
            green: CGFloat(green) / 255,
            blue: CGFloat(blue) / 255,
            alpha: 1
        )
    }

    private func contrastRatio(_ lhs: NSColor, _ rhs: NSColor) -> Double {
        let lighter = max(relativeLuminance(lhs), relativeLuminance(rhs))
        let darker = min(relativeLuminance(lhs), relativeLuminance(rhs))
        return (lighter + 0.05) / (darker + 0.05)
    }

    private func relativeLuminance(_ color: NSColor) -> Double {
        guard let color = color.usingColorSpace(.sRGB) else { return 0 }

        func linear(_ component: CGFloat) -> Double {
            let value = Double(component)
            return value <= 0.04045
                ? value / 12.92
                : pow((value + 0.055) / 1.055, 2.4)
        }

        return
            0.2126 * linear(color.redComponent) +
            0.7152 * linear(color.greenComponent) +
            0.0722 * linear(color.blueComponent)
    }
}
