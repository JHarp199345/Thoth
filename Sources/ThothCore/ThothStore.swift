import Foundation

public final class ThothStore {
    public let root: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(root: URL? = nil) throws {
        let appSupport = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        self.root = root ?? appSupport.appending(path: "Thoth", directoryHint: .isDirectory)
        self.encoder = JSONEncoder()
        self.encoder.dateEncodingStrategy = .iso8601
        self.encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        self.decoder = JSONDecoder()
        self.decoder.dateDecodingStrategy = .iso8601
        try FileManager.default.createDirectory(at: self.root.appending(path: "snapshots"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: self.root.appending(path: "plans"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: self.root.appending(path: "ledger"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: self.root.appending(path: "duplicates"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: self.root.appending(path: "comparisons"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: self.root.appending(path: "transactions"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: self.root.appending(path: "constitutions"), withIntermediateDirectories: true)
    }

    @discardableResult
    public func save(snapshot: InventorySnapshot) throws -> URL {
        let url = root.appending(path: "snapshots/\(snapshot.id.uuidString).json")
        try encoder.encode(snapshot).write(to: url, options: .atomic)
        return url
    }

    @discardableResult
    public func save(proposal: MoveProposal) throws -> URL {
        let url = root.appending(path: "plans/\(proposal.id.uuidString).json")
        try encoder.encode(proposal).write(to: url, options: .atomic)
        return url
    }

    @discardableResult
    public func save(ledgerEntry: ChangeLedgerEntry) throws -> URL {
        let url = root.appending(path: "ledger/\(ledgerEntry.id.uuidString).json")
        try encoder.encode(ledgerEntry).write(to: url, options: .atomic)
        return url
    }

    @discardableResult
    public func save(duplicateReport: DuplicateReport) throws -> URL {
        let url = root.appending(path: "duplicates/\(duplicateReport.id.uuidString).json")
        try encoder.encode(duplicateReport).write(to: url, options: .atomic)
        return url
    }

    @discardableResult
    public func save(comparisonReport: SnapshotComparisonReport) throws -> URL {
        let url = root.appending(path: "comparisons/\(comparisonReport.id.uuidString).json")
        try encoder.encode(comparisonReport).write(to: url, options: .atomic)
        return url
    }

    @discardableResult
    public func save(transaction: PlannedTransaction) throws -> URL {
        let url = root.appending(path: "transactions/\(transaction.id.uuidString).json")
        try encoder.encode(transaction).write(to: url, options: .atomic)
        return url
    }

    @discardableResult
    public func save(constitution: ProjectConstitution) throws -> URL {
        let url = root.appending(path: "constitutions/\(constitution.id.uuidString).json")
        try encoder.encode(constitution).write(to: url, options: .atomic)
        return url
    }

    public func constitutions() throws -> [ProjectConstitution] {
        let directory = root.appending(path: "constitutions", directoryHint: .isDirectory)
        let urls = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.contentModificationDateKey])
            .filter { $0.pathExtension == "json" }
        return try urls.map { try decoder.decode(ProjectConstitution.self, from: Data(contentsOf: $0)) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    public func constitution(forProjectHome projectHome: String) throws -> ProjectConstitution? {
        let normalized = URL(fileURLWithPath: projectHome).standardizedFileURL.path
        return try constitutions().first { $0.projectHome == normalized }
    }

    public func transactions() throws -> [PlannedTransaction] {
        let directory = root.appending(path: "transactions", directoryHint: .isDirectory)
        let urls = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.contentModificationDateKey])
            .filter { $0.pathExtension == "json" }
        return try urls.map { try decoder.decode(PlannedTransaction.self, from: Data(contentsOf: $0)) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    public func plannerProvider() throws -> LocalModelProvider {
        let url = root.appending(path: "planner-provider.json")
        guard FileManager.default.fileExists(atPath: url.path) else { return .ollamaQwen }
        return try decoder.decode(LocalModelProvider.self, from: Data(contentsOf: url))
    }

    public func save(plannerProvider: LocalModelProvider) throws {
        let url = root.appending(path: "planner-provider.json")
        try encoder.encode(plannerProvider).write(to: url, options: .atomic)
    }
}
