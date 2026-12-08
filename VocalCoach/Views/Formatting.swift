import Foundation

enum AppFormatting {
    static func duration(_ duration: TimeInterval, locale: Locale) -> String {
        let totalSeconds = max(0, Int(duration))
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(
            format: "%02d:%02d",
            locale: locale,
            arguments: [minutes, seconds]
        )
    }

    static func timestamp(_ timestamp: TimeInterval, locale: Locale) -> String {
        duration(timestamp, locale: locale)
    }

    static func date(_ date: Date, locale: Locale) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    static func number(
        _ value: Double,
        locale: Locale,
        fractionDigits: Int = 1
    ) -> String {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .decimal
        formatter.minimumFractionDigits = fractionDigits
        formatter.maximumFractionDigits = fractionDigits
        formatter.usesGroupingSeparator = false
        return formatter.string(from: NSNumber(value: value)) ?? "0"
    }

    static func percent(_ value: Double, locale: Locale, fractionDigits: Int = 0) -> String {
        number(value * 100, locale: locale, fractionDigits: fractionDigits)
    }
}
