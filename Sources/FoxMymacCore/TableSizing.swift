import Foundation

/// Höhe einer Tabelle, die innerhalb einer scrollenden Seite steht.
///
/// Eine SwiftUI-`Table` scrollt selbst. Steht sie in einer `ScrollView`, bekommt sie nur ihre
/// Mindesthöhe und zeigt dann kaum Zeilen. Deshalb bekommt sie eine feste Höhe, die sich nach der
/// Zeilenzahl richtet und bei `maxVisibleRows` endet; darüber scrollt die Tabelle selbst.
public enum TableSizing {
    /// Zeilenhöhe einer macOS-Tabelle in Standardgröße (pt).
    public static let rowHeight: Double = 24
    /// Höhe der Spaltenköpfe (pt).
    public static let headerHeight: Double = 28
    /// Höchstens so viele Zeilen sind ohne Scrollen sichtbar.
    public static let maxVisibleRows = 12

    /// Höhe für `rowCount` Zeilen, mindestens eine, höchstens `maxVisibleRows`.
    public static func height(rowCount: Int, maxVisibleRows: Int = TableSizing.maxVisibleRows) -> Double {
        let cap = max(maxVisibleRows, 1)
        let visible = min(max(rowCount, 1), cap)
        return headerHeight + Double(visible) * rowHeight
    }
}
