/// Display values for one raw Compact axis.
public struct MonitorAxis: Sendable {
    /// Signed counts, preserving excursions beyond the descriptor range.
    public let text: String
    /// Fraction of the half-track, from −1 to +1.
    public let travel: Double

    /// Clamp visual travel only. Positive readings carry an explicit plus sign.
    public init(_ value: Int32) {
        self.text = value > 0 ? "+\(value)" : String(value)
        self.travel = Self.fraction(value)
    }

    static func fraction(_ value: Int32) -> Double {
        return min(1, max(-1, Double(value) / Double(CompactDeviceDefinition.axisRange.upperBound)))
    }
}
