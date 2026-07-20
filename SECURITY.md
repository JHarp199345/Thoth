# Security policy

## Security posture

Thoth handles information about local files and is being designed around least privilege, local-first storage, explicit review, and a future guarded-undo model. It is pre-release software and must not be treated as a security product or used as the only safeguard for important data.

The current implementation intentionally has no filesystem execution capability. Its move-related capability is a review-only preflight record, not a move operation.

## Supported versions

There is no supported stable release yet. The `main` branch is the pre-release development line.

## Reporting a vulnerability

Please **do not** open a public issue for a suspected vulnerability or a path that could expose local files. Use GitHub’s private vulnerability reporting for this repository when it is enabled, or contact the repository owner privately through GitHub to arrange a secure reporting channel.

Include a clear description, affected revision, reproduction steps, and the smallest safe proof of concept. Do not include real personal file paths, secrets, or private documents.

## Scope priorities

Reports are especially valuable when they involve:

- unexpected reads or writes outside a user-selected scope;
- unsafe handling of symlinks, package contents, protected folders, or hidden files;
- accidental execution, overwrite, deletion, or unreviewed move behavior;
- local MCP tools exposing broader capabilities than documented;
- local planner data reaching an unintended endpoint;
- Chronicle or undo records that cannot be trusted or audited.

## Disclosure

The project will acknowledge valid reports, work toward a fix, and publish a clear remediation note when it is safe to do so. A fuller disclosure process and a dedicated reporting address will be established before the first stable release.
