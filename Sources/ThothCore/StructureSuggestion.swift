import Foundation

public struct ProjectStructureSuggestion: Codable, Identifiable, Sendable {
    public let id: UUID
    public let createdAt: Date
    public let projectHome: String
    public let suggestedConstitution: ProjectConstitution
    public let evidence: [String]
    public let cautions: [String]

    public init(projectHome: String, suggestedConstitution: ProjectConstitution, evidence: [String], cautions: [String]) {
        self.id = UUID()
        self.createdAt = .now
        self.projectHome = projectHome
        self.suggestedConstitution = suggestedConstitution
        self.evidence = evidence
        self.cautions = cautions
    }
}

/// Produces an editable local policy draft. It does not write to the scanned project.
public enum ProjectStructureSuggester {
    public static func suggest(for projectURL: URL) throws -> ProjectStructureSuggestion {
        let home = projectURL.standardizedFileURL
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: home.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            throw CocoaError(.fileNoSuchFile)
        }

        let children = try FileManager.default.contentsOfDirectory(
            at: home,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )
        let names = Set(children.map(\.lastPathComponent))
        let lowerNames = Set(names.map { $0.lowercased() })
        var evidence: [String] = []

        let softwareMarkers = [".git", "Package.swift", "pyproject.toml", "Cargo.toml", "go.mod", "Gemfile", "pom.xml", "build.gradle", "package.json"]
        let reportingMarkers = ["raw", "data", "datasets", "reports", "research", "sources", "notebooks"]
        let creativeMarkers = ["assets", "media", "renders", "footage", "exports", "photos", "audio"]
        let clientMarkers = ["clients", "deliverables", "briefs", "invoices"]

        func matching(_ markers: [String]) -> [String] { markers.filter { names.contains($0) || lowerNames.contains($0.lowercased()) } }
        let softwareMatches = matching(softwareMarkers)
        let reportingMatches = matching(reportingMarkers)
        let creativeMatches = matching(creativeMarkers)
        let clientMatches = matching(clientMarkers)

        if !softwareMatches.isEmpty { evidence.append("Software markers: \(softwareMatches.joined(separator: ", "))") }
        if !reportingMatches.isEmpty { evidence.append("Research/reporting markers: \(reportingMatches.joined(separator: ", "))") }
        if !creativeMatches.isEmpty { evidence.append("Creative/media markers: \(creativeMatches.joined(separator: ", "))") }
        if !clientMatches.isEmpty { evidence.append("Client-work markers: \(clientMatches.joined(separator: ", "))") }

        let archetype: ProjectArchetype
        if softwareMatches.count >= max(reportingMatches.count, creativeMatches.count, clientMatches.count), !softwareMatches.isEmpty {
            archetype = .software
        } else if reportingMatches.count >= max(creativeMatches.count, clientMatches.count), !reportingMatches.isEmpty {
            archetype = .researchReporting
        } else if !creativeMatches.isEmpty {
            archetype = .creativeMedia
        } else if !clientMatches.isEmpty {
            archetype = .clientWork
        } else {
            archetype = .custom
            evidence.append("No strong archetype markers were found at the project root.")
        }

        var policy = ProjectConstitutionFactory.make(projectHome: home.path, archetype: archetype)
        let rawCandidates = archetype == .researchReporting
            ? ["raw", "data", "datasets", "sources", "inputs"]
            : ["raw", "data", "datasets", "inputs"]
        policy.rawInputPaths = existingPaths(rawCandidates, in: lowerNames)
        policy.workingPaths = existingPaths(["src", "source", "work", "notebooks", "drafts", "tests"], in: lowerNames, fallback: policy.workingPaths)
        policy.outputPaths = existingPaths(["reports", "output", "outputs", "exports", "deliverables", "dist", "build", "renders"], in: lowerNames, fallback: policy.outputPaths)
        policy.archivePaths = existingPaths(["archive", "archives"], in: lowerNames)

        let protected = [".git", ".github", "node_modules", ".venv", "venv", "Pods", ".build", "DerivedData"]
        policy.protectedPaths = protected.filter { names.contains($0) }
        if policy.protectedPaths.isEmpty && archetype == .software { policy.protectedPaths = [".git", "node_modules", ".venv", "venv"] }
        policy.suggestionInstructions = [
            "This is a draft based on folder evidence, not an instruction to move files.",
            "Keep recognized project metadata and dependency folders protected.",
            "Ask before creating any missing folder or proposing any path change."
        ]

        var cautions = ["This draft has not modified the project or created folders."]
        if archetype == .custom { cautions.append("Discuss this project with the planning assistant before accepting a schema; the visible folder evidence is ambiguous.") }
        if names.contains(".git") { cautions.append("This appears to be a version-controlled project. Future move proposals must scan references before any execution.") }
        return ProjectStructureSuggestion(projectHome: home.path, suggestedConstitution: policy, evidence: evidence, cautions: cautions)
    }

    private static func existingPaths(_ candidates: [String], in lowerNames: Set<String>, fallback: [String] = []) -> [String] {
        let found = candidates.filter { lowerNames.contains($0.lowercased()) }
        return found.isEmpty ? fallback : found
    }
}
