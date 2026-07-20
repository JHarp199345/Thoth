#if canImport(XCTest)
import Foundation
import XCTest
@testable import ThothCore

final class ThothCoreSafetyTests: XCTestCase {
    private var temporaryRoot: URL!
    private let manager = FileManager.default

    override func setUpWithError() throws {
        temporaryRoot = manager.temporaryDirectory
            .appendingPathComponent("ThothSafetyTests-\(UUID().uuidString)", isDirectory: true)
        try manager.createDirectory(at: temporaryRoot, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let temporaryRoot, manager.fileExists(atPath: temporaryRoot.path) {
            try manager.removeItem(at: temporaryRoot)
        }
    }

    func testProposalStartsReadOnlyAndClampsConfidence() {
        let proposal = PlanEngine().proposeMove(
            source: URL(fileURLWithPath: "/tmp/source.txt"),
            destination: URL(fileURLWithPath: "/tmp/destination.txt"),
            reason: "Test proposal",
            confidence: 150
        )

        XCTAssertEqual(proposal.status, .proposed)
        XCTAssertEqual(proposal.confidence, 100)
    }

    func testScanRemainsWithinSelectedFolderAndSkipsManagedDescendants() throws {
        let selected = try directory("selected-project")
        let outside = try directory("outside")
        let ordinary = selected.appendingPathComponent("notes.txt")
        let hiddenGit = selected.appendingPathComponent(".git", isDirectory: true)
        let dependencies = selected.appendingPathComponent("node_modules", isDirectory: true)
        let symlink = selected.appendingPathComponent("outside-link")

        try write("ordinary", to: ordinary)
        try manager.createDirectory(at: hiddenGit, withIntermediateDirectories: true)
        try manager.createDirectory(at: dependencies, withIntermediateDirectories: true)
        try write("git state", to: hiddenGit.appendingPathComponent("config"))
        try write("dependency", to: dependencies.appendingPathComponent("package.js"))
        try write("outside", to: outside.appendingPathComponent("private.txt"))
        try manager.createSymbolicLink(at: symlink, withDestinationURL: outside)

        let snapshot = try InventoryScanner().scan(roots: [selected])
        let paths = Set(snapshot.items.map(\.path))

        XCTAssertTrue(paths.allSatisfy { $0 == selected.path || $0.hasPrefix(selected.path + "/") })
        XCTAssertTrue(paths.contains(ordinary.path))
        XCTAssertTrue(paths.contains(hiddenGit.path))
        XCTAssertTrue(paths.contains(dependencies.path))
        XCTAssertTrue(paths.contains(symlink.path))
        XCTAssertFalse(paths.contains(hiddenGit.appendingPathComponent("config").path))
        XCTAssertFalse(paths.contains(dependencies.appendingPathComponent("package.js").path))
        XCTAssertFalse(paths.contains(outside.appendingPathComponent("private.txt").path))
        XCTAssertEqual(snapshot.items.first(where: { $0.path == symlink.path })?.kind, .symbolicLink)
    }

    func testDuplicateReportDoesNotAlterCandidateFiles() throws {
        let folder = try directory("duplicates")
        let first = folder.appendingPathComponent("first.txt")
        let second = folder.appendingPathComponent("second.txt")
        let different = folder.appendingPathComponent("different.txt")
        try write("same content", to: first)
        try write("same content", to: second)
        try write("different content", to: different)
        let originalFirst = try Data(contentsOf: first)
        let originalSecond = try Data(contentsOf: second)

        let snapshot = try InventoryScanner().scan(roots: [folder])
        let report = DuplicateFinder().findExactDuplicates(in: snapshot)

        XCTAssertEqual(report.groups.count, 1)
        XCTAssertEqual(Set(report.groups[0].paths), Set([first.path, second.path]))
        XCTAssertEqual(try Data(contentsOf: first), originalFirst)
        XCTAssertEqual(try Data(contentsOf: second), originalSecond)
        XCTAssertTrue(manager.fileExists(atPath: different.path))
    }

    func testSnapshotComparisonSeparatesMoveChangeAndMissingItems() {
        let date = Date(timeIntervalSinceReferenceDate: 10)
        let later = Date(timeIntervalSinceReferenceDate: 20)
        let before = InventorySnapshot(roots: ["/project"], items: [
            item(path: "/project/unchanged.txt", identifier: "unchanged", size: 10, modified: date),
            item(path: "/project/old-name.txt", identifier: "moved", size: 10, modified: date),
            item(path: "/project/changed.txt", identifier: "changed", size: 10, modified: date),
            item(path: "/project/missing.txt", identifier: "missing", size: 10, modified: date)
        ])
        let after = InventorySnapshot(roots: ["/project"], items: [
            item(path: "/project/unchanged.txt", identifier: "unchanged", size: 10, modified: date),
            item(path: "/project/new-name.txt", identifier: "moved", size: 10, modified: date),
            item(path: "/project/changed.txt", identifier: "changed", size: 11, modified: later),
            item(path: "/project/new.txt", identifier: "new", size: 5, modified: later)
        ])

        let report = SnapshotComparator().compare(before: before, after: after)

        XCTAssertEqual(report.counts[.unchanged], 1)
        XCTAssertEqual(report.counts[.moved], 1)
        XCTAssertEqual(report.counts[.modified], 1)
        XCTAssertEqual(report.counts[.added], 1)
        XCTAssertEqual(report.counts[.missing], 1)
    }

    func testPreflightRecordsReferenceWarningWithoutMovingSource() throws {
        let project = try directory("project")
        let reports = project.appendingPathComponent("reports", isDirectory: true)
        try manager.createDirectory(at: reports, withIntermediateDirectories: true)
        let source = reports.appendingPathComponent("report.md")
        let destination = project.appendingPathComponent("archive/report.md")
        try write("report body", to: source)
        try write("{ \"reportPath\": \"\(source.path)\" }", to: project.appendingPathComponent("config.json"))

        let proposal = PlanEngine().proposeMove(source: source, destination: destination, reason: "Archive completed report", confidence: 80)
        let transaction = TransactionPlanner().preflight(proposal: proposal)

        XCTAssertTrue(manager.fileExists(atPath: source.path))
        XCTAssertFalse(manager.fileExists(atPath: destination.path))
        XCTAssertEqual(try String(contentsOf: source), "report body")
        XCTAssertTrue(transaction.findings.contains { $0.code == "reference-review" && $0.severity == .warning })
        XCTAssertFalse(transaction.findings.contains { $0.severity == .blocker })
    }

    func testPreflightBlocksExistingDestinationWithoutOverwritingAnything() throws {
        let project = try directory("conflict-project")
        let source = project.appendingPathComponent("source.txt")
        let destination = project.appendingPathComponent("destination.txt")
        try write("source", to: source)
        try write("existing destination", to: destination)

        let proposal = PlanEngine().proposeMove(source: source, destination: destination, reason: "Test conflict", confidence: 50)
        let transaction = TransactionPlanner().preflight(proposal: proposal)

        XCTAssertFalse(transaction.canStage)
        XCTAssertTrue(transaction.findings.contains { $0.code == "destination-exists" && $0.severity == .blocker })
        XCTAssertEqual(try String(contentsOf: source), "source")
        XCTAssertEqual(try String(contentsOf: destination), "existing destination")
    }

    func testChronicleMetadataStaysOutsideProjectAndReloads() throws {
        let project = try directory("policy-project")
        let metadata = temporaryRoot.appendingPathComponent("ThothMetadata", isDirectory: true)
        let store = try ThothStore(root: metadata)
        let policy = ProjectConstitutionFactory.make(projectHome: project.path, archetype: .software)
        let transaction = TransactionPlanner().preflight(
            proposal: PlanEngine().proposeMove(
                source: project.appendingPathComponent("missing.txt"),
                destination: project.appendingPathComponent("new.txt"),
                reason: "Persistence test",
                confidence: 25
            )
        )

        let policyURL = try store.save(constitution: policy)
        let transactionURL = try store.save(transaction: transaction)

        XCTAssertTrue(policyURL.path.hasPrefix(metadata.path + "/"))
        XCTAssertTrue(transactionURL.path.hasPrefix(metadata.path + "/"))
        XCTAssertFalse(manager.fileExists(atPath: project.appendingPathComponent("constitutions").path))
        XCTAssertEqual(try store.constitution(forProjectHome: project.path)?.id, policy.id)
        XCTAssertEqual(try store.transactions().first?.id, transaction.id)
    }

    private func directory(_ name: String) throws -> URL {
        let url = temporaryRoot.appendingPathComponent(name, isDirectory: true)
        try manager.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func write(_ value: String, to url: URL) throws {
        try value.data(using: .utf8)!.write(to: url)
    }

    private func item(path: String, identifier: String, size: Int64, modified: Date) -> InventoryItem {
        InventoryItem(
            path: path,
            kind: .file,
            safetyZone: .ordinary,
            byteCount: size,
            createdAt: modified,
            modifiedAt: modified,
            fileIdentifier: identifier,
            projectMarkers: []
        )
    }
}
#endif
