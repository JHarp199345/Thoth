import Foundation
import ThothCore

enum CommandError: Error, LocalizedError {
    case usage

    var errorDescription: String? {
        "Usage:\n  thoth scan <folder> [<folder> ...]\n  thoth suggest-constitution <project-home>\n  thoth pulse <project-home>\n  thoth duplicates <snapshot-path>\n  thoth compare <before-snapshot> <after-snapshot>\n  thoth preflight <source> <destination> <reason>\n  thoth constitution <project-home> <archetype>\n  thoth constitutions\n  thoth propose <source> <destination> <reason>"
    }
}

func run() throws {
    let arguments = Array(CommandLine.arguments.dropFirst())
    guard let command = arguments.first else { throw CommandError.usage }
    let store = try ThothStore()
    switch command {
    case "pulse":
        guard arguments.count == 2 else { throw CommandError.usage }
        let pulse = try ProjectPulseBuilder.build(for: URL(fileURLWithPath: arguments[1]), store: store)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        print(String(decoding: try encoder.encode(pulse), as: UTF8.self))
    case "suggest-constitution":
        guard arguments.count == 2 else { throw CommandError.usage }
        let suggestion = try ProjectStructureSuggester.suggest(for: URL(fileURLWithPath: arguments[1]))
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        print(String(decoding: try encoder.encode(suggestion), as: UTF8.self))
    case "scan":
        let paths = arguments.dropFirst()
        guard !paths.isEmpty else { throw CommandError.usage }
        let roots = paths.map { URL(fileURLWithPath: $0).standardizedFileURL }
        let snapshot = try InventoryScanner().scan(roots: roots)
        let storedAt = try store.save(snapshot: snapshot)
        let zones = Dictionary(grouping: snapshot.items, by: \.safetyZone).mapValues(\.count)
        print("Read-only snapshot saved: \(storedAt.path)")
        print("Items: \(snapshot.items.count) | ordinary: \(zones[.ordinary, default: 0]) | protected/managed: \(snapshot.items.count - zones[.ordinary, default: 0])")
    case "propose":
        guard arguments.count >= 4 else { throw CommandError.usage }
        let source = URL(fileURLWithPath: arguments[1]).standardizedFileURL
        let destination = URL(fileURLWithPath: arguments[2]).standardizedFileURL
        let reason = arguments.dropFirst(3).joined(separator: " ")
        let proposal = PlanEngine().proposeMove(source: source, destination: destination, reason: reason, confidence: 50)
        let storedAt = try store.save(proposal: proposal)
        print("Proposal stored: \(storedAt.path)")
        print("References requiring review: \(proposal.referenceFindings.count)")
    case "duplicates":
        guard arguments.count == 2 else { throw CommandError.usage }
        let snapshotURL = URL(fileURLWithPath: arguments[1])
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let snapshot = try decoder.decode(InventorySnapshot.self, from: Data(contentsOf: snapshotURL))
        let report = DuplicateFinder().findExactDuplicates(in: snapshot)
        let storedAt = try store.save(duplicateReport: report)
        print("Exact duplicate report saved: \(storedAt.path)")
        print("Hashed candidate files: \(report.scannedFileCount) | unavailable/skipped: \(report.skippedFileCount) | groups: \(report.groups.count)")
    case "compare":
        guard arguments.count == 3 else { throw CommandError.usage }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let before = try decoder.decode(InventorySnapshot.self, from: Data(contentsOf: URL(fileURLWithPath: arguments[1])))
        let after = try decoder.decode(InventorySnapshot.self, from: Data(contentsOf: URL(fileURLWithPath: arguments[2])))
        let report = SnapshotComparator().compare(before: before, after: after)
        let storedAt = try store.save(comparisonReport: report)
        let counts = report.counts
        print("Snapshot comparison saved: \(storedAt.path)")
        print("unchanged: \(counts[.unchanged, default: 0]) | new: \(counts[.added, default: 0]) | moved: \(counts[.moved, default: 0]) | modified: \(counts[.modified, default: 0]) | missing: \(counts[.missing, default: 0])")
    case "preflight":
        guard arguments.count >= 4 else { throw CommandError.usage }
        let source = URL(fileURLWithPath: arguments[1]).standardizedFileURL
        let destination = URL(fileURLWithPath: arguments[2]).standardizedFileURL
        let reason = arguments.dropFirst(3).joined(separator: " ")
        let proposal = PlanEngine().proposeMove(source: source, destination: destination, reason: reason, confidence: 50)
        let transaction = TransactionPlanner().preflight(proposal: proposal)
        let storedAt = try store.save(transaction: transaction)
        print("Read-only preflight saved: \(storedAt.path)")
        print("Stageable: \(transaction.canStage) | references: \(proposal.referenceFindings.count) | findings: \(transaction.findings.count)")
    case "constitution":
        guard arguments.count == 3, let archetype = ProjectArchetype(rawValue: arguments[2]) else { throw CommandError.usage }
        let policy = ProjectConstitutionFactory.make(projectHome: URL(fileURLWithPath: arguments[1]).standardizedFileURL.path, archetype: archetype)
        let storedAt = try store.save(constitution: policy)
        print("Project constitution saved: \(storedAt.path)")
    case "constitutions":
        let policies = try store.constitutions()
        if policies.isEmpty { print("No project constitutions saved.") }
        for policy in policies { print("\(policy.archetype.rawValue)\t\(policy.projectHome)") }
    default:
        throw CommandError.usage
    }
}

do {
    try run()
} catch {
    fputs("Thoth: \(error.localizedDescription)\n", stderr)
    exit(1)
}
