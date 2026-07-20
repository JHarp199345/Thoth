<p align="center">
  <img src="Assets/thoth-logo.png" width="180" alt="Thoth — an ibis holding a document" />
</p>

<h1 align="center">Thoth</h1>

<p align="center">
  <strong>A local-first chronicler for files, projects, and the decisions around them.</strong><br />
  <em>Organize. Understand. Create.</em>
</p>

<p align="center">
  <a href="#what-thoth-is">What it is</a> ·
  <a href="#safety-first">Safety</a> ·
  <a href="PRIVACY.md">Privacy</a> ·
  <a href="TESTING.md">Verification</a> ·
  <a href="#try-it">Try it</a> ·
  <a href="#local-ai-and-agent-integration">Integrations</a> ·
  <a href="#roadmap">Roadmap</a>
</p>

> **Status: pre-release foundation.** Thoth can inventory folders, compare snapshots, find exact duplicates, draft project organization policies, and record review-only move proposals. It **cannot move, rename, delete, or reorganize your files** in the current build.

## What Thoth is

Thoth is for people who want to understand their filing system before changing it.

It begins with a read-only inventory of a user-chosen folder. From there, it keeps a local Chronicle of snapshots, suggested structures, duplicate reports, comparisons, and proposed changes. The aim is not to impose one neat-looking hierarchy on every computer. It is to help each project keep a structure that makes sense for the work it contains.

Thoth is especially intended for projects that produce a lot of material—research, reports, code, media, client work, and personal records—where “just put it somewhere” becomes expensive later.

## Safety first

The product rule is simple: **understand first; propose second; change only with explicit, reviewable approval.**

| Thoth does today | Thoth deliberately does not do today |
| --- | --- |
| Scan a selected folder without changing it | Scan your whole computer by default |
| Store snapshots and metadata in its own app data folder | Write its ledger inside your project folders |
| Identify exact duplicate candidates | Delete duplicates |
| Compare two snapshots | Quietly “fix” differences |
| Draft a project organization policy | Apply a universal folder scheme |
| Create a preflight record for a proposed move | Move, rename, delete, refactor, or overwrite files |
| Surface literal-path references for review | Claim a project is safe to restructure without evidence |

Thoth’s own metadata lives here:

```text
~/Library/Application Support/Thoth/
```

That keeps snapshots, policy drafts, plans, and future history separate from the folders being examined.

## The organization model

One organization style is not right for every project. Thoth uses three layers instead:

1. **Universal safety rules** — user-scoped scans, protected zones, no silent overwrite, staged review, local history, and guarded undo in a future execution release.
2. **Project archetypes** — useful starting points such as software, research/reporting, creative/media, personal records, client work, and an unstructured inbox.
3. **Project constitutions** — an editable, project-specific agreement about inputs, working files, outputs, archives, protected folders, naming, references, and questions Thoth must ask before it suggests a change.

The result is meant to be understandable: you should be able to say where a report belongs and why, rather than hope an organizer’s rules happen to agree with you.

## What works now

- Read-only inventory snapshots for one or more folders.
- Safety-zone and project-marker classification.
- Exact duplicate reports using file hashes.
- Snapshot comparison for new, missing, changed, and moved-looking files.
- Editable project constitutions and deterministic structure suggestions.
- A persistent local Chronicle for snapshots, plans, reports, and policy metadata.
- Review-only move preflight with an initial literal-path reference audit.
- A native macOS SwiftUI app, command-line interface, browser prototype, and local MCP bridge.
- Optional local-planner support for Ollama and OpenAI-compatible local servers such as LM Studio.

## Try it

### Requirements

- macOS 14 or later
- Swift 6 toolchain / Xcode command-line tools
- Full Xcode is required to execute XCTest locally; the GitHub macOS workflow runs the test suite independently.

Build and run the command-line tool:

```sh
git clone https://github.com/JHarp199345/Thoth.git
cd Thoth
swift build
swift run thoth scan /path/to/a/folder
```

The scan is read-only. It prints the path to the saved snapshot, which you can use with the other review commands.

```sh
# Draft an editable policy for a project—prints JSON, changes no project files.
swift run thoth suggest-constitution /path/to/project

# Save a chosen starting policy for a project.
swift run thoth constitution /path/to/project software

# Read compact project facts and relevant Chronicle information.
swift run thoth pulse /path/to/project

# Find exact duplicate candidates in a snapshot.
swift run thoth duplicates /path/to/snapshot.json

# Compare two snapshots.
swift run thoth compare /path/to/before.json /path/to/after.json

# Record a move proposal for review only. This never moves the file.
swift run thoth preflight /old/path /new/path "Why this might belong there"
```

To explore the native app during development:

```sh
swift run ThothApp
```

To open the browser-based interface prototype:

```sh
python3 Prototype/thoth_preview_server.py
```

Then visit `http://127.0.0.1:4173`.

## Local AI and agent integration

AI is an optional advisor, not an authority.

When enabled, Thoth gives a local model only the policy draft and the text the user explicitly enters. It can suggest an archetype, a structure, alternatives, confidence, and questions to resolve. Deterministic checks and human review remain in control.

Thoth also offers a local [MCP bridge](mcp/README.md) for compatible tools such as Hermes, Codex, Claude Code, and Odysseus. Its exposed tools are intentionally narrow:

- `project_pulse` — read compact local project context.
- `suggest_constitution` — draft an editable organization policy.
- `chronicle_status` — inspect review/preflight history.
- `preflight_move` — record a review-only proposal; it never moves a file.

The bridge uses standard input/output, opens no network port, and exposes no shell, delete, rename, refactor, or execution tool. See [INTEGRATIONS.md](INTEGRATIONS.md) for the agent-facing contract.

For the current local-data boundary, see the [privacy statement](PRIVACY.md). To report a security concern responsibly, see [SECURITY.md](SECURITY.md).

Thoth's independent static-analysis layers are documented in [TESTING.md](TESTING.md), with [SonarQube Cloud setup](SONARQUBE.md) kept separate so its access token never enters source control.

## License

Thoth is licensed under the [Apache License 2.0](LICENSE). The license permits use, modification, and redistribution while including an express patent grant and preserving required notices.

## Roadmap

Before Thoth becomes a general-purpose organizer, it needs:

- a review screen for every proposed change, individually and in batches;
- guarded execution with conflict handling, reference-aware checks, verification, and true undo;
- a durable Chronicle that records every approved action and its outcome;
- stronger test coverage for scanning, plans, references, execution, undo, and failure recovery;
- a polished installable macOS application;
- clear privacy documentation and an independent security review.

Malware and security review are a separate future capability. Thoth should eventually be able to surface relevant signals from established scanners and rules, but it will not pretend that an organization tool is an antivirus product.

## A note on trust

File organization software earns trust slowly. Thoth will not ask for trust because it has an attractive interface or an AI label. It has to earn it through constrained permissions, transparent plans, reversible changes, careful testing, and plain language about what it knows and what it does not.

Until those pieces are in place, treat Thoth as a safe planning and inventory tool—not as an automatic cleaner.
