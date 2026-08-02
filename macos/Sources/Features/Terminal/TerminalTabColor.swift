import AppKit
import SwiftUI

enum TerminalTabColor: Int, CaseIterable, Codable {
    case none
    case blue
    case purple
    case pink
    case red
    case orange
    case yellow
    case green
    case teal
    case graphite
    case lime
    case cyan
    case indigo
    case magenta
    case rose
    case brown
    case slate

    var localizedName: String {
        switch self {
        case .none:
            return "None"
        case .blue:
            return "Blue"
        case .purple:
            return "Purple"
        case .pink:
            return "Pink"
        case .red:
            return "Red"
        case .orange:
            return "Orange"
        case .yellow:
            return "Yellow"
        case .green:
            return "Green"
        case .teal:
            return "Teal"
        case .graphite:
            return "Graphite"
        case .lime:
            return "Lime"
        case .cyan:
            return "Cyan"
        case .indigo:
            return "Indigo"
        case .magenta:
            return "Magenta"
        case .rose:
            return "Rose"
        case .brown:
            return "Brown"
        case .slate:
            return "Slate"
        }
    }

    var displayColor: NSColor? {
        palette.flatMap { NSColor(hex: $0.accent) }
    }

    /// The terminal background for this color, chosen to remain readable with
    /// the foreground of the tab's original theme.
    func backgroundColor(for baseColor: NSColor, foreground: NSColor) -> NSColor? {
        guard let palette else { return nil }
        guard let preferred = NSColor(
            hex: baseColor.isLightColor ? palette.light : palette.dark
        ) else { return nil }
        let quantizedPreferred = Self.quantized(preferred)

        if Self.contrastRatio(quantizedPreferred, foreground) >= Self.minimumContrastRatio {
            return quantizedPreferred
        }
        return Self.adjustedBackground(quantizedPreferred, for: foreground)
    }

    private static let minimumContrastRatio = 4.5

    /// Minimally blend the palette color toward whichever of black or white
    /// provides the stronger contrast until it meets the target.
    private static func adjustedBackground(_ color: NSColor, for foreground: NSColor) -> NSColor {
        let blackContrast = contrastRatio(.black, foreground)
        let whiteContrast = contrastRatio(.white, foreground)
        let target: NSColor = blackContrast >= whiteContrast ? .black : .white

        var failingFraction: CGFloat = 0
        var passingFraction: CGFloat = 1
        var passingColor = Self.quantized(target)
        for _ in 0..<16 {
            let fraction = (failingFraction + passingFraction) / 2
            let candidate = quantized(blend(color, toward: target, fraction: fraction))
            if contrastRatio(candidate, foreground) >= minimumContrastRatio {
                passingFraction = fraction
                passingColor = candidate
            } else {
                failingFraction = fraction
            }
        }

        return passingColor
    }

    private static func blend(_ color: NSColor, toward target: NSColor, fraction: CGFloat) -> NSColor {
        guard let color = color.usingColorSpace(.sRGB),
              let target = target.usingColorSpace(.sRGB) else { return target }

        return NSColor(
            srgbRed: color.redComponent + (target.redComponent - color.redComponent) * fraction,
            green: color.greenComponent + (target.greenComponent - color.greenComponent) * fraction,
            blue: color.blueComponent + (target.blueComponent - color.blueComponent) * fraction,
            alpha: 1
        )
    }

    /// Match the RGB8 representation passed to the Ghostty surface API so
    /// contrast decisions use the exact color that the renderer receives.
    private static func quantized(_ color: NSColor) -> NSColor {
        guard let color = color.usingColorSpace(.sRGB) else { return color }

        func component(_ value: CGFloat) -> CGFloat {
            CGFloat(UInt8((value * 255).rounded())) / 255
        }

        return NSColor(
            srgbRed: component(color.redComponent),
            green: component(color.greenComponent),
            blue: component(color.blueComponent),
            alpha: 1
        )
    }

    private static func contrastRatio(_ lhs: NSColor, _ rhs: NSColor) -> Double {
        let lighter = max(relativeLuminance(lhs), relativeLuminance(rhs))
        let darker = min(relativeLuminance(lhs), relativeLuminance(rhs))
        return (lighter + 0.05) / (darker + 0.05)
    }

    private static func relativeLuminance(_ color: NSColor) -> Double {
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

    /// Each hue has a saturated menu/tab accent plus restrained light and dark
    /// backgrounds. The background values preserve strong contrast with the
    /// foreground from the user's original theme.
    private var palette: (accent: String, light: String, dark: String)? {
        switch self {
        case .none:
            return nil
        case .blue:
            return ("3E63DD", "E1E9FF", "132C4B")
        case .purple:
            return ("8E4EC6", "F3E7FC", "301C3B")
        case .pink:
            return ("D23197", "FCE5F3", "3B0A2A")
        case .red:
            return ("E5484D", "FFE5E5", "3B1219")
        case .orange:
            return ("F76B15", "FFEAD5", "3B1A0A")
        case .yellow:
            return ("E5A000", "FFF6C2", "35290F")
        case .green:
            return ("30A46C", "DDF3E4", "123524")
        case .teal:
            return ("12A594", "D9F3EE", "10302B")
        case .graphite:
            return ("6F6E69", "E9E9E7", "262625")
        case .lime:
            return ("93C926", "E9F9C7", "1B311E")
        case .cyan:
            return ("05A2C2", "D8F3F6", "0D2D34")
        case .indigo:
            return ("5753C6", "E6E7FF", "202248")
        case .magenta:
            return ("AB4ABA", "F9E5F7", "3B142F")
        case .rose:
            return ("E54666", "FFE5EC", "3B0F1E")
        case .brown:
            return ("AD7F58", "F2E5D5", "2D211C")
        case .slate:
            return ("687076", "E8EEF2", "1B2730")
        }
    }

    func swatchImage(selected: Bool) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        return NSImage(size: size, flipped: false) { rect in
            let circleRect = rect.insetBy(dx: 1, dy: 1)
            let circlePath = NSBezierPath(ovalIn: circleRect)

            if let fillColor = self.displayColor {
                fillColor.setFill()
                circlePath.fill()
            } else {
                NSColor.clear.setFill()
                circlePath.fill()
                NSColor.quaternaryLabelColor.setStroke()
                circlePath.lineWidth = 1
                circlePath.stroke()
            }

            if self == .none {
                let slash = NSBezierPath()
                slash.move(to: NSPoint(x: circleRect.minX + 2, y: circleRect.minY + 2))
                slash.line(to: NSPoint(x: circleRect.maxX - 2, y: circleRect.maxY - 2))
                slash.lineWidth = 1.5
                NSColor.secondaryLabelColor.setStroke()
                slash.stroke()
            }

            if selected {
                let highlight = NSBezierPath(ovalIn: rect.insetBy(dx: 0.5, dy: 0.5))
                highlight.lineWidth = 2
                NSColor.controlAccentColor.setStroke()
                highlight.stroke()
            }

            return true
        }
    }
}

// MARK: - Menu View

/// A SwiftUI view displaying a color palette for tab color selection.
/// Used as a custom view inside an NSMenuItem in the tab context menu.
struct TabColorMenuView: View {
    @State private var currentSelection: TerminalTabColor
    let onSelect: (TerminalTabColor) -> Void

    init(selectedColor: TerminalTabColor, onSelect: @escaping (TerminalTabColor) -> Void) {
        self._currentSelection = State(initialValue: selectedColor)
        self.onSelect = onSelect
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("Tab & Terminal Background")
                .padding(.bottom, 2)

            ForEach(Self.paletteRows, id: \.self) { row in
                HStack(spacing: 2) {
                    ForEach(row, id: \.self) { color in
                        TabColorSwatch(
                            color: color,
                            isSelected: color == currentSelection
                        ) {
                            currentSelection = color
                            onSelect(color)
                        }
                    }
                }
            }

            Button {
                currentSelection = .none
                onSelect(.none)
            } label: {
                Label(
                    "Use Theme Background",
                    systemImage: currentSelection == .none ? "checkmark" : "circle.slash"
                )
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
        }
        .padding(.leading, Self.leadingPadding)
        .padding(.trailing, 12)
        .padding(.top, 4)
        .padding(.bottom, 4)
    }

    static let paletteRows: [[TerminalTabColor]] = [
        [.red, .orange, .yellow, .lime],
        [.green, .teal, .cyan, .blue],
        [.indigo, .purple, .magenta, .pink],
        [.rose, .brown, .slate, .graphite],
    ]

    /// Leading padding to align with the menu's icon gutter.
    /// macOS 26 introduced icons in menus, requiring additional padding.
    private static var leadingPadding: CGFloat {
        if #available(macOS 26.0, *) {
            return 40
        } else {
            return 12
        }
    }
}

/// A single color swatch button in the tab color palette.
private struct TabColorSwatch: View {
    let color: TerminalTabColor
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if color == .none {
                    Image(systemName: isSelected ? "circle.slash" : "circle")
                        .foregroundStyle(.secondary)
                } else if let displayColor = color.displayColor {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle.fill")
                        .foregroundStyle(Color(nsColor: displayColor))
                }
            }
            .font(.system(size: 16))
            .frame(width: 20, height: 20)
        }
        .buttonStyle(.plain)
        .help(color.localizedName)
    }
}
