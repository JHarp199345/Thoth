import Foundation

public final class InventoryScanner {
    private let manager = FileManager.default
    private let managedDirectoryNames: Set<String> = [".git", "node_modules", ".venv", "venv", "env", "site-packages", "DerivedData", "Pods", ".build", "build", "dist", "vendor", ".tox", "__pycache__", "Caches"]
    private let applicationManagedRootNames: Set<String> = [".agentsmith", ".android", ".cache", ".cargo", ".claude", ".codex", ".config", ".continue", ".copilot", ".cursor", ".firebender", ".hermes", ".junie", ".local", ".npm", ".rustup", ".screenpipe", ".vscode"]
    private let strongProjectMarkers: Set<String> = [".git", "Package.swift", "pyproject.toml", "Cargo.toml"]

    public init() {}

    public func scan(roots: [URL]) throws -> InventorySnapshot {
        var items: [InventoryItem] = []
        for root in roots {
            items.append(try item(for: root))
            let keys: Set<URLResourceKey> = [.isDirectoryKey, .isSymbolicLinkKey, .fileSizeKey, .creationDateKey, .contentModificationDateKey, .fileResourceIdentifierKey, .nameKey]
            guard let enumerator = manager.enumerator(at: root, includingPropertiesForKeys: Array(keys), options: [.skipsPackageDescendants]) as? FileManager.DirectoryEnumerator else { continue }
            for case let url as URL in enumerator {
                let scannedItem = try item(for: url)
                items.append(scannedItem)
                // Dependency and build trees are catalogued as managed boundaries, but are
                // not traversed. Their descendants are not independent human projects.
                if scannedItem.kind == .directory && (managedDirectoryNames.contains(url.lastPathComponent) || isInsideApplicationManagedRoot(url)) {
                    enumerator.skipDescendants()
                }
            }
        }
        return InventorySnapshot(roots: roots.map(\.path), items: items)
    }

    private func item(for url: URL) throws -> InventoryItem {
        let values = try url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey, .fileSizeKey, .creationDateKey, .contentModificationDateKey, .fileResourceIdentifierKey, .nameKey])
        let kind: ItemKind
        if values.isSymbolicLink == true { kind = .symbolicLink }
        else if values.isDirectory == true { kind = .directory }
        else { kind = .file }
        let name = values.name ?? url.lastPathComponent
        let markers = kind == .directory ? detectProjectMarkers(at: url) : []
        let zone = safetyZone(for: url, name: name, markers: markers)
        let identifier = values.fileResourceIdentifier.map { String(describing: $0) }
        return InventoryItem(
            path: url.path,
            kind: kind,
            safetyZone: zone,
            byteCount: values.fileSize.map(Int64.init),
            createdAt: values.creationDate,
            modifiedAt: values.contentModificationDate,
            fileIdentifier: identifier,
            projectMarkers: markers
        )
    }

    private func detectProjectMarkers(at url: URL) -> [String] {
        if isInsideApplicationManagedRoot(url) || url.pathComponents.contains("Library") { return [] }
        guard let children = try? manager.contentsOfDirectory(atPath: url.path) else { return [] }
        return children.filter { child in
            strongProjectMarkers.contains(child) || child.hasSuffix(".xcodeproj") || child.hasSuffix(".xcworkspace")
        }.sorted()
    }

    private func safetyZone(for url: URL, name: String, markers: [String]) -> SafetyZone {
        let path = url.standardized.path
        if path == "/System" || path.hasPrefix("/System/") || path == "/Applications" || path.hasPrefix("/Applications/") { return .protectedSystem }
        if path.contains("/Library/") || path.hasSuffix("/Library") { return .applicationManaged }
        if isInsideApplicationManagedRoot(url) { return .applicationManaged }
        if managedDirectoryNames.contains(name) { return .projectManaged }
        if name.hasPrefix(".") { return .hiddenMetadata }
        if !markers.isEmpty { return .projectManaged }
        return .ordinary
    }

    private func isInsideApplicationManagedRoot(_ url: URL) -> Bool {
        url.pathComponents.contains { applicationManagedRootNames.contains($0) }
    }
}
