# Contributing to Thoth

Thank you for taking an interest in Thoth. It is an early, safety-sensitive project: a helpful suggestion is valuable, but an unreviewed filesystem action is not.

## Before opening a change

1. Read the [README](README.md), [privacy statement](PRIVACY.md), and [integration contract](INTEGRATIONS.md).
2. Keep the current boundary intact: no silent move, rename, delete, overwrite, refactor, or arbitrary execution behavior.
3. Discuss large behavior or architecture changes in an issue before investing in an implementation.

## Development checks

```sh
swift build
swift test
```

If a change touches the MCP bridge, also verify that its tool list remains narrow and that inspection tools advertise themselves as read-only.

## Good contributions

- Tests for inventories, comparison, duplicate detection, preflight, and failure handling.
- Better native consent and review experiences.
- Clearer documentation and accessibility improvements.
- Reference-aware safety checks that fail closed when evidence is incomplete.
- Reproducible bug reports with paths and filenames anonymized.

## Changes that need design discussion first

- Any operation that changes a user’s files.
- Whole-machine scanning, background monitoring, or automatic cleanup.
- New network access, analytics, telemetry, or remote AI behavior.
- Security-scanner integration or privilege escalation.
- Changes to the Chronicle or undo model.

## Pull requests

Keep each pull request small, explain the user-visible behavior, list tests run, and call out privacy or safety implications. A passing build is necessary but never sufficient evidence that a filesystem-affecting design is safe.

## License

The project does not yet include an open-source license. Until one is chosen, outside use, redistribution, and contribution terms have not been granted. This will be resolved before inviting general contributions.
