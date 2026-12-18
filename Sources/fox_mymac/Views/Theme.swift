import SwiftUI
import FoxMymacCore

/// Fox-Orange als Akzent (Design-Brief UI-v2, geprüfte Werte, Kontrast >= 4,5:1)
/// plus Statusfarben. Hell/Dunkel folgen dem System; keine festen Hintergründe.
enum FoxTheme {
    static func accentText(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0xFDBA74) : Color(hex: 0xB3400A)
    }

    static func accentFill(_ scheme: ColorScheme) -> Color {
        Color(hex: 0xC2410C)
    }

    static func ok(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x6EE7B7) : Color(hex: 0x166534)
    }

    static func warn(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0xFCD34D) : Color(hex: 0x92400E)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// Feste SF-Symbol-Zuordnung je Status (nie nur Farbe).
enum StatusSymbol {
    static func symbol(for level: SecurityLevel) -> String {
        switch level {
        case .ok: "checkmark.circle"
        case .warn, .off: "exclamationmark.triangle"
        case .info: "clock"
        }
    }
}
