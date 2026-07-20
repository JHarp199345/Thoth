import SwiftUI
import UniformTypeIdentifiers
import ThothCore

@main
struct ThothApp: App {
    var body: some Scene {
        WindowGroup("Thoth") {
            ThothWindow()
                .frame(minWidth: 960, minHeight: 640)
        }
    }
}

@MainActor
final class ThothViewModel: ObservableObject {
    @Published var savedPolicies: [ProjectConstitution] = []
    @Published var transactions: [PlannedTransaction] = []
    @Published var draft: ProjectConstitution?
    @Published var planningAdvice: LocalPlanningAdvice?
    @Published var isPlanning = false
    @Published var plannerProvider: LocalModelProvider = .ollamaQwen
    @Published var evidence: [String] = []
    @Published var caution = "Choose a project folder to make a read-only draft."
    @Published var isImporting = false
    @Published var error: String?

    private var store: ThothStore?

    init() { reloadPolicies() }

    func reloadPolicies() {
        do {
            let store = try ThothStore()
            self.store = store
            savedPolicies = try store.constitutions()
            transactions = try store.transactions()
            plannerProvider = try store.plannerProvider()
        } catch { self.error = error.localizedDescription }
    }

    func inspect(_ url: URL) {
        do {
            let suggestion = try ProjectStructureSuggester.suggest(for: url)
            draft = suggestion.suggestedConstitution
            evidence = suggestion.evidence
            caution = suggestion.cautions.joined(separator: " ")
            error = nil
        } catch { self.error = "Thoth could not inspect that folder: \(error.localizedDescription)" }
    }

    func saveDraft() {
        guard let draft else { return }
        do {
            let store = try store ?? ThothStore()
            _ = try store.save(constitution: draft)
            self.store = store
            reloadPolicies()
            caution = "Saved locally. Thoth has not changed any project file."
        } catch { self.error = "Thoth could not save that policy: \(error.localizedDescription)" }
    }

    func askLocalPlanner(notes: String) {
        guard let draft else { return }
        isPlanning = true
        planningAdvice = nil
        Task {
            defer { self.isPlanning = false }
            do {
                self.planningAdvice = try await LocalPlanner().advise(on: draft, userNotes: notes, provider: self.plannerProvider)
            } catch {
                self.error = error.localizedDescription
            }
        }
    }

    func savePlannerProvider() {
        do {
            let store = try store ?? ThothStore()
            try store.save(plannerProvider: plannerProvider)
            self.store = store
        } catch { self.error = "Thoth could not save local AI settings: \(error.localizedDescription)" }
    }
}

enum ThothScreen: Hashable {
    case projects
    case chronicle
    case policy(UUID)
}

struct ThothWindow: View {
    @StateObject private var model = ThothViewModel()
    @State private var selection: ThothScreen? = .projects

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Label("Projects", systemImage: "sparkles").tag(ThothScreen.projects)
                Label("Chronicle", systemImage: "clock.arrow.circlepath").tag(ThothScreen.chronicle)
                Section("Saved constitutions") {
                    ForEach(model.savedPolicies) { policy in
                        Label {
                            VStack(alignment: .leading, spacing: 3) {
                            Text(URL(fileURLWithPath: policy.projectHome).lastPathComponent).fontWeight(.medium)
                            Text(policy.archetype.rawValue).font(.caption).foregroundStyle(.secondary)
                            }
                        } icon: { Image(systemName: "folder") }
                        .tag(ThothScreen.policy(policy.id))
                    }
                }
            }
            .navigationTitle("THOTH")
            .frame(minWidth: 220)
        } detail: {
            Group {
                switch selection ?? .projects {
                case .projects:
                    ProjectsView(model: model)
                case .chronicle:
                    ChronicleView(transactions: model.transactions)
                case .policy(let id):
                    if let policy = model.savedPolicies.first(where: { $0.id == id }) {
                        PolicyDetailView(policy: policy)
                    } else { ContentUnavailableView("Policy unavailable", systemImage: "exclamationmark.triangle") }
                }
            }
        }
    }
}

struct ProjectsView: View {
    @ObservedObject var model: ThothViewModel
    @State private var planningNotes = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 7) {
                            Text("Project constitutions").font(.system(size: 32, weight: .medium, design: .serif))
                            Text("Define how a project should be understood before Thoth proposes any future organization.")
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Choose project folder") { model.isImporting = true }
                            .buttonStyle(.borderedProminent)
                    }

                    GroupBox("Read-only first draft") {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(model.caution)
                            if !model.evidence.isEmpty {
                                Divider()
                                Text("Folder evidence").font(.headline)
                                ForEach(model.evidence, id: \.self) { Text("• \($0)").font(.subheadline) }
                            }
                        }.frame(maxWidth: .infinity, alignment: .leading).padding(4)
                    }

                    if let draft = model.draft {
                        ConstitutionEditor(policy: binding(for: draft), save: model.saveDraft)
                        LocalPlanningPanel(
                            notes: $planningNotes,
                            advice: model.planningAdvice,
                            isPlanning: model.isPlanning,
                            provider: $model.plannerProvider,
                            saveProvider: model.savePlannerProvider,
                            ask: { model.askLocalPlanner(notes: planningNotes) }
                        )
                    } else {
                        ContentUnavailableView("No draft yet", systemImage: "folder.badge.questionmark", description: Text("Choose one project folder. Thoth will inspect it without changing it."))
                    }
            }
            .padding(30)
        }
        .fileImporter(isPresented: $model.isImporting, allowedContentTypes: [.folder], allowsMultipleSelection: false) { result in
            if case .success(let urls) = result, let url = urls.first { model.inspect(url) }
        }
        .alert("Thoth", isPresented: Binding(get: { model.error != nil }, set: { if !$0 { model.error = nil } })) {
            Button("OK", role: .cancel) { model.error = nil }
        } message: { Text(model.error ?? "") }
    }

    private func binding(for current: ProjectConstitution) -> Binding<ProjectConstitution> {
        Binding(get: { model.draft ?? current }, set: { model.draft = $0 })
    }
}

struct LocalPlanningPanel: View {
    @Binding var notes: String
    let advice: LocalPlanningAdvice?
    let isPlanning: Bool
    @Binding var provider: LocalModelProvider
    let saveProvider: () -> Void
    let ask: () -> Void

    var body: some View {
        GroupBox("Plan with local AI") {
            VStack(alignment: .leading, spacing: 12) {
                Text("The selected local model receives only this draft policy and the notes you enter below. It can suggest changes, but cannot save or apply them.")
                    .font(.footnote).foregroundStyle(.secondary)
                Picker("Local AI provider", selection: $provider.kind) {
                    ForEach(LocalModelProviderKind.allCases, id: \.self) { Text($0.displayName).tag($0) }
                }
                TextField("Endpoint", text: $provider.endpoint).textFieldStyle(.roundedBorder)
                TextField("Model", text: $provider.model).textFieldStyle(.roundedBorder)
                Button("Save local AI settings", action: saveProvider).buttonStyle(.bordered)
                TextEditor(text: $notes).frame(minHeight: 90).font(.body)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(.quaternary))
                Button(isPlanning ? "Planning…" : "Ask for a policy draft", action: ask)
                    .buttonStyle(.bordered).disabled(isPlanning || notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if let advice {
                    Divider()
                    Text(advice.summary).font(.headline)
                    if !advice.suggestedChanges.isEmpty {
                        Text("Suggested changes").fontWeight(.semibold)
                        ForEach(advice.suggestedChanges) { change in
                            Text("• \(change.field): \(change.recommendation) — \(change.reason)").font(.subheadline)
                        }
                    }
                    if !advice.questions.isEmpty {
                        Text("Questions").fontWeight(.semibold)
                        ForEach(advice.questions, id: \.self) { Text("• \($0)").font(.subheadline) }
                    }
                    if !advice.risks.isEmpty {
                        Text("Cautions").fontWeight(.semibold)
                        ForEach(advice.risks, id: \.self) { Text("• \($0)").font(.subheadline).foregroundStyle(.secondary) }
                    }
                    Text("These are suggestions only. Edit the constitution yourself, then save it if you agree.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }.frame(maxWidth: .infinity, alignment: .leading).padding(4)
        }
    }
}

struct PolicyDetailView: View {
    let policy: ProjectConstitution
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(URL(fileURLWithPath: policy.projectHome).lastPathComponent).font(.system(size: 32, weight: .medium, design: .serif))
                Text(policy.projectHome).foregroundStyle(.secondary).textSelection(.enabled)
                GroupBox("Approved project constitution") {
                    Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 12) {
                        GridRow { Text("Type").fontWeight(.semibold); Text(policy.archetype.rawValue) }
                        GridRow { Text("Inputs").fontWeight(.semibold); Text(list(policy.rawInputPaths)) }
                        GridRow { Text("Work").fontWeight(.semibold); Text(list(policy.workingPaths)) }
                        GridRow { Text("Outputs").fontWeight(.semibold); Text(list(policy.outputPaths)) }
                        GridRow { Text("Archive").fontWeight(.semibold); Text(list(policy.archivePaths)) }
                        GridRow { Text("Protected").fontWeight(.semibold); Text(list(policy.protectedPaths)) }
                    }.frame(maxWidth: .infinity, alignment: .leading).padding(4)
                }
                GroupBox("Safety boundary") {
                    Text("This policy describes the project. It does not authorize a move, deletion, rename, or refactor. Those require a separate reviewed transaction.")
                        .foregroundStyle(.secondary).padding(4)
                }
            }.padding(30).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    private func list(_ values: [String]) -> String { values.isEmpty ? "None specified" : values.joined(separator: ", ") }
}

struct ChronicleView: View {
    let transactions: [PlannedTransaction]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Chronicle").font(.system(size: 32, weight: .medium, design: .serif))
                Text("A factual record of Thoth planning activity. No file execution is hidden here.").foregroundStyle(.secondary)
                if transactions.isEmpty {
                    ContentUnavailableView("No transactions yet", systemImage: "clock.badge.questionmark", description: Text("Read-only preflight plans will appear here before any future execution exists."))
                } else {
                    ForEach(transactions) { transaction in
                        GroupBox {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack { Text(transaction.state.rawValue.capitalized).fontWeight(.semibold); Spacer(); Text(transaction.createdAt, style: .date).foregroundStyle(.secondary) }
                                Text(transaction.proposal.reason)
                                Text("\(transaction.proposal.sourcePath) → \(transaction.proposal.destinationPath)").font(.footnote).foregroundStyle(.secondary).textSelection(.enabled)
                                Text("Preflight findings: \(transaction.findings.count). This record did not execute a file move.").font(.footnote).foregroundStyle(.secondary)
                            }.frame(maxWidth: .infinity, alignment: .leading).padding(4)
                        }
                    }
                }
            }.padding(30).frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct ConstitutionEditor: View {
    @Binding var policy: ProjectConstitution
    let save: () -> Void

    var body: some View {
        GroupBox("Editable constitution draft") {
            VStack(alignment: .leading, spacing: 13) {
                Text("Project type: \(policy.archetype.rawValue)").font(.headline)
                pathField("Inputs", \ProjectConstitution.rawInputPaths)
                pathField("Work", \ProjectConstitution.workingPaths)
                pathField("Outputs", \ProjectConstitution.outputPaths)
                pathField("Archive", \ProjectConstitution.archivePaths)
                pathField("Protected", \ProjectConstitution.protectedPaths)
                Divider()
                Text("Saving records this policy in Thoth. It does not create, move, rename, or delete project files.")
                    .font(.footnote).foregroundStyle(.secondary)
                Button("Save constitution", action: save).buttonStyle(.borderedProminent)
            }.frame(maxWidth: .infinity, alignment: .leading).padding(4)
        }
    }

    private func pathField(_ label: String, _ keyPath: WritableKeyPath<ProjectConstitution, [String]>) -> some View {
        TextField(label, text: Binding(
            get: { policy[keyPath: keyPath].joined(separator: ", ") },
            set: { policy[keyPath: keyPath] = $0.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty } }
        ))
        .textFieldStyle(.roundedBorder)
    }
}
