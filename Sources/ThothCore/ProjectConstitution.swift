import Foundation

public enum ProjectArchetype: String, Codable, CaseIterable, Sendable {
    case software
    case researchReporting
    case creativeMedia
    case personalRecords
    case clientWork
    case unstructuredInbox
    case custom
}

public struct ProjectConstitution: Codable, Identifiable, Sendable {
    public let id: UUID
    public let createdAt: Date
    public let projectHome: String
    public var archetype: ProjectArchetype
    public var rawInputPaths: [String]
    public var workingPaths: [String]
    public var outputPaths: [String]
    public var archivePaths: [String]
    public var protectedPaths: [String]
    public var namingConvention: String?
    public var referencePreservationNotes: [String]
    public var suggestionInstructions: [String]

    public init(projectHome: String, archetype: ProjectArchetype) {
        self.id = UUID(); self.createdAt = .now; self.projectHome = projectHome; self.archetype = archetype
        self.rawInputPaths = []; self.workingPaths = []; self.outputPaths = []; self.archivePaths = []
        self.protectedPaths = []; self.namingConvention = nil; self.referencePreservationNotes = []; self.suggestionInstructions = []
    }
}

public enum ProjectConstitutionFactory {
    public static func make(projectHome: String, archetype: ProjectArchetype) -> ProjectConstitution {
        var policy = ProjectConstitution(projectHome: projectHome, archetype: archetype)
        switch archetype {
        case .software:
            policy.workingPaths = ["src", "tests"]
            policy.outputPaths = ["dist", "build"]
            policy.protectedPaths = [".git", "node_modules", ".venv", "venv"]
            policy.referencePreservationNotes = ["Check imports, scripts, manifests, symlinks, and workspace files before a path move."]
        case .researchReporting:
            policy.rawInputPaths = ["raw"]
            policy.workingPaths = ["work"]
            policy.outputPaths = ["reports"]
            policy.archivePaths = ["archive"]
            policy.referencePreservationNotes = ["Preserve source files and record report provenance."]
        default:
            break
        }
        return policy
    }
}
