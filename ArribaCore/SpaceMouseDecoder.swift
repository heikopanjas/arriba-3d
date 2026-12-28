protocol SpaceMouseDecoder {
    /// Returns the new snapshot, or nil without changing state for an invalid report.
    mutating func decode(_ report: InputReport) -> SpaceMouseState?
}
