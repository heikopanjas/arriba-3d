func exercise(_ enabled: Bool, _ optional: Int?) -> Int {
    var count = 0
    if enabled == true {
        count += 1
    }
    else {
        count -= 1
    }
    if enabled == true { count += 1 }
    switch enabled {
        case true: count += 1
        case false: count -= 1
    }
    var remaining = enabled == true ? 1 : 0
    while remaining > 0 {
        remaining -= 1
    }
    repeat {
        remaining += 1
    } while remaining < (optional ?? 1)
    for value in [count] {
        count += value
    }
    if enabled == true && optional != nil { count += 1 }
    if enabled == true || optional != nil { count += 1 }
    guard let optional else { return count }
    do {
        return try checkedSum(count, optional, enabled)
    }
    catch {
        return count
    }
}
