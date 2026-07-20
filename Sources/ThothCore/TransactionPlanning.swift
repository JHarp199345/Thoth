import Foundation

public enum PreflightSeverity: String, Codable, Sendable { case info, warning, blocker }
public enum TransactionState: String, Codable, Sendable { case draft, staged, approved, executed, undoReady, repairRequired, rejected }

public struct PreflightFinding: Codable, Identifiable, Sendable {
    public let id: UUID
    public let severity: PreflightSeverity
    public let code: String
    public let detail: String

    public init(severity: PreflightSeverity, code: String, detail: String) {
        self.id = UUID(); self.severity = severity; self.code = code; self.detail = detail
    }
}

public struct MovePrecondition: Codable, Sendable {
    public let sourcePath: String
    public let expectedFileIdentifier: String?
    public let expectedModifiedAt: Date?
    public let destinationMustNotExist: Bool
}

public struct PlannedTransaction: Codable, Identifiable, Sendable {
    public let id: UUID
    public let createdAt: Date
    public let proposal: MoveProposal
    public let preconditions: MovePrecondition
    public let findings: [PreflightFinding]
    public var state: TransactionState

    public init(proposal: MoveProposal, preconditions: MovePrecondition, findings: [PreflightFinding], state: TransactionState = .draft) {
        self.id = UUID(); self.createdAt = .now; self.proposal = proposal; self.preconditions = preconditions; self.findings = findings; self.state = state
    }

    public var canStage: Bool { !findings.contains { $0.severity == .blocker } }
}

public final class TransactionPlanner {
    private let manager = FileManager.default
    public init() {}

    /// Produces a reviewable transaction only. It never moves a file or edits a reference.
    public func preflight(proposal: MoveProposal) -> PlannedTransaction {
        let source = URL(fileURLWithPath: proposal.sourcePath)
        let destination = URL(fileURLWithPath: proposal.destinationPath)
        var findings: [PreflightFinding] = []
        let values = try? source.resourceValues(forKeys: [.fileResourceIdentifierKey, .contentModificationDateKey, .isDirectoryKey])

        if !manager.fileExists(atPath: source.path) {
            findings.append(.init(severity: .blocker, code: "source-missing", detail: "The source no longer exists at the planned path."))
        }
        if manager.fileExists(atPath: destination.path) {
            findings.append(.init(severity: .blocker, code: "destination-exists", detail: "The destination already exists; Thoth will never overwrite it."))
        }
        if values?.isDirectory == true {
            findings.append(.init(severity: .warning, code: "directory-move", detail: "A directory move can affect references in child projects, scripts, symlinks, and configuration files."))
        }
        for reference in proposal.referenceFindings {
            findings.append(.init(severity: .warning, code: "reference-review", detail: "\(reference.path)\(reference.line.map { ":\($0)" } ?? "") references the old path. A repair edit must be reviewed separately."))
        }
        if proposal.referenceFindings.isEmpty {
            findings.append(.init(severity: .info, code: "no-obvious-text-references", detail: "No literal text-path references were found. Opaque app or database references may still exist."))
        }
        let condition = MovePrecondition(sourcePath: source.path, expectedFileIdentifier: values?.fileResourceIdentifier.map(String.init(describing:)), expectedModifiedAt: values?.contentModificationDate, destinationMustNotExist: true)
        return PlannedTransaction(proposal: proposal, preconditions: condition, findings: findings)
    }
}
