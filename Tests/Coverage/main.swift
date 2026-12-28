enum FixtureError: Error {
    case disabled
}

func checkedSum(_ count: Int, _ value: Int, _ enabled: Bool) throws -> Int {
    guard enabled == true else { throw FixtureError.disabled }
    return count + value
}

print(exercise(true, 2))
if CommandLine.arguments.count > 1 {
    print(exercise(false, nil))
    print(exercise(true, nil))
    print(exercise(false, 2))
}
