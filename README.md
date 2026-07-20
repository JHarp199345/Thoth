# Thoth

Thoth is a local-first filesystem chronicler and organization planner for macOS.

## Current foundation

- Read-only, user-scoped inventory snapshots.
- Protected-zone and project-marker classification.
- A persistent ledger stored in Thoth's own Application Support directory.
- Read-only move proposals with an initial literal-path reference audit.
- Exact-duplicate reports, snapshot comparisons, and a transaction preflight layer.
- No move, rename, delete, or reorganization command exists in this build.

## Organization model

Thoth must not impose one universal folder hierarchy. Its organization policy has three layers:

1. **Universal safety rules** — protected zones, no overwrite, no automatic execution, local chronicle, staged review, verification, and guarded undo.
2. **Project archetypes** — optional starting points such as software, research/reporting, creative/media, personal records, client work, and unstructured inbox.
3. **Project-local constitution** — an editable policy for an individual project: project home, raw inputs, working files, outputs/reports, archive, protected folders, naming conventions, preserved references, and questions Thoth must ask before suggesting a change.

AI is an optional proposal engine at the project-local layer. It receives a compact structured contract, relevant inventory facts, and prior confirmed decisions. It may suggest an archetype or structure with reasons, alternatives, confidence, and risk; deterministic checks and user review remain the authority.

## Release bar for an open-source organizer

Thoth is not ready to be released as a general-purpose organizer until it has a clear privacy model, reliable tests for inventory and transaction safety, a reviewable transaction ledger with guarded undo, reference-aware preflight checks, a native consent UI, documented local integration tools, and an independent security review. The project will stay pre-release until those conditions are met.

## Storage

At runtime, Thoth saves only its metadata, snapshots, plans, and future transaction history in:

`~/Library/Application Support/Thoth/`

It never writes its ledger into the scanned project or report folders.

## Run

```sh
swift run thoth scan /path/to/folder
swift run thoth propose /old/path /new/path "Reason for the proposed move"
```

The first command creates a snapshot. The second creates a plan only; it does not alter any file.
