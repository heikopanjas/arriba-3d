import Foundation
import SwiftOperators
import SwiftParser
import SwiftSyntax

func fail(_ reason: String) -> Never {
    FileHandle.standardError.write(Data((reason + "\n").utf8))
    exit(1)
}

guard CommandLine.arguments.count == 4 else {
    fail("Expected a source file, output file and unique file prefix")
}
let input = CommandLine.arguments[1]
let source = try String(contentsOfFile: input, encoding: .utf8)
let parsed = Parser.parse(source: source)
guard parsed.hasError == false else {
    fail("Cannot parse \(input)")
}
let tree = try OperatorTable.standardOperators.foldAll(parsed)
let visitor = BranchVisitor(tree: tree, prefix: CommandLine.arguments[3])
visitor.walk(tree)
guard visitor.unsupported.isEmpty == true else {
    fail("\(input) \(visitor.unsupported.joined(separator: ", "))")
}
try visitor.instrument(source).write(toFile: CommandLine.arguments[2], atomically: true, encoding: .utf8)
