# Thoth privacy statement

**Effective status: pre-release.** This document describes the behavior of the current source tree, not a promise about future released binaries.

## The short version

Thoth is designed to be local-first. It inventories only folders the person using it selects, stores its own metadata separately, and does not send scanned file contents to a remote service by default.

## What Thoth reads

When a person starts a scan or asks for a project-policy suggestion, Thoth reads metadata and directory structure from the selected local folder. Depending on the command, that can include paths, file names, sizes, dates, hashes for duplicate candidates, and limited literal-path reference findings.

Thoth does not silently begin a whole-computer scan.

## What Thoth writes

The current build writes only Thoth-owned metadata: snapshots, constitutions, duplicate reports, comparisons, proposals, and preflight records. They are stored under:

```text
~/Library/Application Support/Thoth/
```

The current build has no command or MCP tool that moves, renames, deletes, overwrites, or refactors a user’s project files.

## Local AI is optional

The native app can call a local Ollama or OpenAI-compatible server when the person explicitly configures one and asks for planning advice. The request contains the current project-policy draft and the notes typed into the planning panel. It is not intended to include an automatic dump of a folder’s contents.

“Local” depends on the server configuration. A user who points an OpenAI-compatible endpoint at a remote service is responsible for that service’s privacy terms and network behavior.

## Local MCP integrations

Thoth’s MCP bridge runs over standard input/output as a child process. It opens no network port. It exposes a narrow set of project-policy and Chronicle tools; the inspection tools are marked read-only, and the preflight tool records a proposal without moving a file.

## What this project does not claim

Thoth is not an antivirus product, a backup system, a data-recovery tool, or a guarantee that a proposed project reorganization is safe. Do not rely on it as the only copy of important data.

## Before a public release

This statement will be reviewed alongside the app’s permission model, execution/undo design, local-network behavior, and any telemetry decision before a stable release.
