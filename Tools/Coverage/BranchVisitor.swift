import SwiftSyntax

/// Collect insertions at original UTF-8 offsets. Never reprint or modify the source tree.
final class BranchVisitor: SyntaxVisitor {
    private let locations: SourceLocationConverter
    private let prefix: String
    private var insertions: [Int: String] = [:]
    private var nextID = 0
    private(set) var unsupported: [String] = []

    init(tree: Syntax, prefix: String) {
        self.locations = SourceLocationConverter(fileName: prefix, tree: tree)
        self.prefix = prefix
        super.init(viewMode: .sourceAccurate)
    }

    private func register(_ node: some SyntaxProtocol, _ kind: String, _ outcomes: [String]) -> String {
        let location = self.locations.location(for: node.positionAfterSkippingLeadingTrivia)
        let id = "\(self.prefix)-\(self.nextID)"
        self.nextID += 1
        for outcome in outcomes {
            print("\(id).\(outcome)\t\(location.line):\(location.column)\t\(kind)")
        }
        return id
    }

    private func reject(_ node: some SyntaxProtocol) -> Void {
        let location = self.locations.location(for: node.positionAfterSkippingLeadingTrivia)
        self.unsupported.append("\(location.line):\(location.column) unsupported decision \(node.kind)")
    }

    private func wrap(_ node: ExprSyntax, _ method: String = "condition") -> Void {
        let outcomes = method == "condition" ? ["true", "false"] : ["some", "nil"]
        let id = self.register(node, method, outcomes)
        let start = node.positionAfterSkippingLeadingTrivia.utf8Offset
        let end = node.endPositionBeforeTrailingTrivia.utf8Offset
        self.insertions[start, default: ""] += "BranchProbe.\(method)(\"\(id)\", "
        self.insertions[end] = ")" + self.insertions[end, default: ""]
    }

    override func visit(_ node: ConditionElementSyntax) -> SyntaxVisitorContinueKind {
        switch node.condition {
            case .expression(let expression):
                self.wrap(expression)
            case .optionalBinding(let binding):
                if let initializer = binding.initializer {
                    self.wrap(initializer.value, "optional")
                }
                else if let identifier = binding.pattern.as(IdentifierPatternSyntax.self) {
                    let id = self.register(binding, "optional", ["some", "nil"])
                    self.insertions[binding.endPositionBeforeTrailingTrivia.utf8Offset, default: ""] +=
                        " = BranchProbe.optional(\"\(id)\", \(identifier.identifier.text))"
                }
                else {
                    self.reject(node)
                }
            default:
                self.reject(node)
        }
        return .visitChildren
    }

    override func visit(_ node: InfixOperatorExprSyntax) -> SyntaxVisitorContinueKind {
        switch node.operator.trimmedDescription {
            case "&&", "||":
                self.wrap(node.leftOperand)
                self.wrap(node.rightOperand)
            case "??":
                self.wrap(node.leftOperand, "optional")
            default:
                break
        }
        return .visitChildren
    }

    override func visit(_ node: TernaryExprSyntax) -> SyntaxVisitorContinueKind {
        self.wrap(node.condition)
        return .visitChildren
    }

    override func visit(_ node: RepeatStmtSyntax) -> SyntaxVisitorContinueKind {
        self.wrap(node.condition)
        return .visitChildren
    }

    override func visit(_ node: ForStmtSyntax) -> SyntaxVisitorContinueKind {
        if node.awaitKeyword != nil || node.caseKeyword != nil {
            self.reject(node)
        }
        self.wrap(node.sequence, "sequence")
        return .visitChildren
    }

    override func visit(_ node: WhereClauseSyntax) -> SyntaxVisitorContinueKind {
        self.wrap(node.condition)
        return .visitChildren
    }

    override func visit(_ node: SwitchCaseSyntax) -> SyntaxVisitorContinueKind {
        if case .case(let label) = node.label, label.caseItems.count != 1 {
            self.reject(node)
        }
        let id = self.register(node, "switch", ["case"])
        let start = node.statements.positionAfterSkippingLeadingTrivia.utf8Offset
        self.insertions[start, default: ""] += "BranchProbe.hit(\"\(id).case\"); "
        return .visitChildren
    }

    // A single throwing call and an unfiltered catch have two observable outcomes.
    override func visit(_ node: DoStmtSyntax) -> SyntaxVisitorContinueKind {
        guard node.catchClauses.count == 1, let handler = node.catchClauses.first, handler.catchItems.isEmpty == true,
            node.body.tokens(viewMode: .sourceAccurate).filter({ $0.tokenKind == .keyword(.try) }).count == 1
        else {
            self.reject(node)
            return .skipChildren
        }
        let id = self.register(node, "do", ["returned", "caught"])
        let start = handler.body.leftBrace.endPositionBeforeTrailingTrivia.utf8Offset
        self.insertions[start, default: ""] += " BranchProbe.hit(\"\(id).caught\"); "
        self.handled[node.id] = id
        return .visitChildren
    }

    private var handled: [SyntaxIdentifier: String] = [:]

    override func visit(_ node: TryExprSyntax) -> SyntaxVisitorContinueKind {
        var parent = node.parent
        while let ancestor = parent {
            if let id = self.handled[ancestor.id] {
                let start = node.positionAfterSkippingLeadingTrivia.utf8Offset
                let end = node.endPositionBeforeTrailingTrivia.utf8Offset
                self.insertions[start, default: ""] += "BranchProbe.returned(\"\(id)\", "
                self.insertions[end] = ")" + self.insertions[end, default: ""]
                break
            }
            parent = ancestor.parent
        }
        return .visitChildren
    }

    override func visit(_ token: TokenSyntax) -> SyntaxVisitorContinueKind {
        switch token.tokenKind {
            case .poundIf, .keyword(.fallthrough):
                self.reject(token)
            case .postfixQuestionMark:
                if token.parent?.is(OptionalTypeSyntax.self) == false {
                    self.reject(token)
                }
            default:
                break
        }
        return .visitChildren
    }

    func instrument(_ source: String) -> String {
        let bytes = Array(source.utf8)
        var output: [UInt8] = []
        var cursor = 0
        for offset in self.insertions.keys.sorted() {
            output.append(contentsOf: bytes[cursor ..< offset])
            output.append(contentsOf: self.insertions[offset, default: ""].utf8)
            cursor = offset
        }
        output.append(contentsOf: bytes[cursor...])
        return String(decoding: output, as: UTF8.self)
    }
}
