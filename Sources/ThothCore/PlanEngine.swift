import Foundation

public final class PlanEngine {
    public init() {}

    /// Creates a read-only proposal. This method never moves, renames, or edits user files.
    public func proposeMove(source: URL, destination: URL, reason: String, confidence: Int) -> MoveProposal {
        let references = discoverObviousReferences(to: source)
        return MoveProposal(
            sourcePath: source.path,
            destinationPath: destination.path,
            reason: reason,
            confidence: min(max(confidence, 0), 100),
            referenceFindings: references
        )
    }

    private func discoverObviousReferences(to source: URL) -> [ReferenceFinding] {
        var findings: [ReferenceFinding] = []
        let parent = source.deletingLastPathComponent()
        let oldPath = source.path
        let allowedExtensions: Set<String> = ["json", "yaml", "yml", "toml", "plist", "md", "txt", "sh", "py", "js", "ts", "tsx", "swift", "rb"]
        guard let enumerator = FileManager.default.enumerator(at: parent, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { return findings }
        for case let candidate as URL in enumerator {
            guard allowedExtensions.contains(candidate.pathExtension.lowercased()), candidate != source else { continue }
            guard let text = try? String(contentsOf: candidate, encoding: .utf8) else { continue }
            for (offset, line) in text.split(separator: "\n", omittingEmptySubsequences: false).enumerated() where line.contains(oldPath) {
                findings.append(ReferenceFinding(path: candidate.path, line: offset + 1, kind: "literal-path", confidence: "high", detail: "Contains the current absolute path."))
            }
        }
        return findings
    }
}
