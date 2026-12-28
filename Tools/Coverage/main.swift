import Foundation
import SwiftOperators
import SwiftParser
import SwiftSyntax

func fail(_ reason: String) -> Never {
    FileHandle.standardError.write(Data((reason + "\n").utf8))
    exit(1)
}

// LLVM may omit pure type declarations. Reject bodies, initializers, default
// arguments, macros and anything outside the small set of known declarations.
func containsImplementation(_ node: Syntax) -> Bool {
    if let attribute = node.as(AttributeSyntax.self), attribute.trimmedDescription == "@MainActor" {
        return false
    }
    if node.as(ExprSyntax.self) != nil || node.is(CodeBlockSyntax.self) || node.is(AttributeSyntax.self) {
        return true
    }
    return node.children(viewMode: .sourceAccurate).contains(where: containsImplementation)
}

func isDeclarationOnly(_ file: SourceFileSyntax) -> Bool {
    guard file.statements.isEmpty == false, containsImplementation(Syntax(file)) == false else {
        return false
    }
    return file.statements.allSatisfy { item in
        let declaration = Syntax(item.item)
        return declaration.is(ProtocolDeclSyntax.self) || declaration.is(EnumDeclSyntax.self) || declaration.is(StructDeclSyntax.self)
    }
}

let checkingDeclarations = CommandLine.arguments.count == 3 && CommandLine.arguments[2] == "--declarations"
guard checkingDeclarations == true || CommandLine.arguments.count == 4 else {
    fail("Expected a source file, output file and unique file prefix")
}
let input = CommandLine.arguments[1]
let source = try String(contentsOfFile: input, encoding: .utf8)
let parsed = Parser.parse(source: source)
guard parsed.hasError == false else {
    fail("Cannot parse \(input)")
}
if checkingDeclarations == true {
    guard isDeclarationOnly(parsed) == true else {
        fail("Missing LLVM coverage for executable or unclassified source: \(input)")
    }
    exit(0)
}
let tree = try OperatorTable.standardOperators.foldAll(parsed)
let visitor = BranchVisitor(tree: tree, prefix: CommandLine.arguments[3])
visitor.walk(tree)
guard visitor.unsupported.isEmpty == true else {
    fail("\(input) \(visitor.unsupported.joined(separator: ", "))")
}
try visitor.instrument(source).write(toFile: CommandLine.arguments[2], atomically: true, encoding: .utf8)
