import Foundation

/// Compact, read-only project context intended for local agents and command-line clients.
public struct ProjectPulse: Codable, Sendable {
    public let generatedAt: Date
    public let projectHome: String
    public let constitution: ProjectConstitution?
    public let recentTransactions: [PlannedTransaction]
    public let capabilities: [String]
    public let safetyBoundary: String

    public init(projectHome: String, constitution: ProjectConstitution?, recentTransactions: [PlannedTransaction]) {
        self.generatedAt = .now
        self.projectHome = projectHome
        self.constitution = constitution
        self.recentTransactions = recentTransactions
        self.capabilities = [
            "read-only inventory and project-policy draft",
            "duplicate and snapshot comparison reports",
            "reference-aware move preflight plans",
            "local AI policy suggestions"
        ]
        self.safetyBoundary = "Thoth currently cannot execute moves, deletes, renames, refactors, or repairs. All returned information is read-only context or an unapproved proposal."
    }
}

public enum ProjectPulseBuilder {
    public static func build(for projectHome: URL, store: ThothStore) throws -> ProjectPulse {
        let home = projectHome.standardizedFileURL.path
        let policy = try store.constitution(forProjectHome: home)
        let transactions = try store.transactions().filter {
            $0.proposal.sourcePath.hasPrefix(home + "/") || $0.proposal.destinationPath.hasPrefix(home + "/")
        }.prefix(10)
        return ProjectPulse(projectHome: home, constitution: policy, recentTransactions: Array(transactions))
    }
}
