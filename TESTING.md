# Thoth verification strategy

No single tool can certify that a filesystem organizer is safe. Thoth uses multiple kinds of evidence, each with a different job.

## Checks already in the repository

| Layer | Tool | What it can show | What it cannot show |
| --- | --- | --- | --- |
| Behavioral correctness | Swift unit tests | Known scenarios keep behaving as intended | Unknown cases or a good product design |
| Build reproducibility | GitHub Actions on macOS | The Swift package builds and tests in a clean runner | Real users' data and permissions |
| Static security analysis | GitHub CodeQL | Certain security and correctness patterns in Swift and Python | Every logic or filesystem-safety flaw |
| Dependency maintenance | Dependabot | GitHub Action references stay current | That a new version is safe for Thoth |
| Public secret detection | GitHub secret scanning | Known credential patterns committed to a public repository | Every secret or local secret exposure |

## Additional free layers worth using

### SonarQube Community Build

SonarQube Community Build supports Swift and Python, so it is a useful second static-analysis opinion alongside CodeQL. We should connect it to Thoth after choosing the local/server project configuration and make its findings advisory at first. A scanner should be calibrated against real findings before it becomes a merge gate.

Thoth is configured for the related hosted service, SonarQube Cloud, through a token-free project file and GitHub workflow. The scan becomes active only after a maintainer creates the `SONAR_TOKEN` repository secret; setup details are in [SONARQUBE.md](SONARQUBE.md).

### Semgrep Community Edition

Semgrep is a free, local static-analysis engine with community rules and custom rules. It is a good fit for the Python MCP bridge, workflow/configuration files, and simple project-specific guardrails. It should complement—not replace—Swift tests and CodeQL.

### OpenSSF Scorecard

OpenSSF Scorecard is free for public repositories and evaluates repository hygiene: branch protection, pinned actions, security policy, dependency updates, and release practices. It measures the project’s public engineering posture, not the safety of a particular file move.

## What we will test before execution exists

The critical suite is not a generic “does it compile?” check. It must prove, with isolated temporary folders, that:

1. a scan stays within selected roots and handles protected areas conservatively;
2. duplicate detection and comparisons never modify input files;
3. a preflight operation writes only a Thoth-owned Chronicle record;
4. reference findings force review rather than authorize a change;
5. saved constitutions, plans, and snapshots reload faithfully;
6. any future executor refuses unsafe destinations, conflicts, and incomplete audit evidence;
7. undo restores only what a verified Thoth transaction changed—and never guesses.

## How findings are handled

Automated findings are leads, not verdicts. Every finding is triaged as one of: confirmed issue, false positive with reason, accepted risk with owner and review date, or insufficient evidence. A green dashboard never substitutes for manual review, a backup, or a user’s explicit approval.

## Local test-runner note

Thoth's XCTest safety suite is compiled by the Swift toolchain. Running it locally requires a full Xcode installation with the XCTest runner; Apple Command Line Tools alone can build the bundle but may not execute it. The repository's macOS GitHub Actions workflow is the independent execution check when full Xcode is unavailable locally.
