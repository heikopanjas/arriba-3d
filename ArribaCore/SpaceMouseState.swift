/// A complete raw snapshot for one connection, in signed device counts.
struct SpaceMouseState: Sendable, Equatable {
    var translation: SIMD3<Int32> = .zero
    var rotation: SIMD3<Int32> = .zero
    var pressedButtons: Set<Int> = []
}
