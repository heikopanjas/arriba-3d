import Foundation
import Synchronization

// Compiled only in the disposable instrumented project. The runner replaces
// the directory literal with a fresh path for each suite.
enum BranchProbe {
    private static let recorded = Mutex<Set<String>>([])

    static func hit(_ id: String) -> Void {
        let first = Self.recorded.withLock { values in
            return values.insert(id).inserted
        }
        guard first == true else { return }
        let path = "__HIT_DIRECTORY__" + "/" + id
        precondition(FileManager.default.createFile(atPath: path, contents: nil))
    }

    static func condition(_ id: String, _ value: Bool) -> Bool {
        Self.hit(id + (value == true ? ".true" : ".false"))
        return value
    }

    static func returned<Value>(_ id: String, _ result: Value) -> Value {
        Self.hit(id + ".returned")
        return result
    }

    static func optional<Value>(_ id: String, _ value: Value?) -> Value? {
        Self.hit(id + (value == nil ? ".nil" : ".some"))
        return value
    }

    static func sequence<Base: Sequence>(_ id: String, _ base: Base) -> AnySequence<Base.Element> {
        return AnySequence {
            var iterator = base.makeIterator()
            return AnyIterator<Base.Element> {
                return Self.optional(id, iterator.next())
            }
        }
    }
}
