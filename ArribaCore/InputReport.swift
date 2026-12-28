struct InputReport: Sendable {
    let id: UInt8
    /// The transport removes the report ID before handing over these bytes.
    let payload: [UInt8]
}
