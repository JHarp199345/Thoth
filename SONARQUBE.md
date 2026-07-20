# SonarQube Cloud setup

Thoth uses SonarQube Cloud as an independent static-analysis layer alongside GitHub CodeQL. It is intentionally advisory at first: findings are reviewed and calibrated before a quality gate is allowed to block changes.

## One-time maintainer setup

1. Sign in to [SonarQube Cloud](https://sonarcloud.io/) with the GitHub account that owns `JHarp199345/Thoth`.
2. Import the `JHarp199345/Thoth` repository into the `jharp199345` organization.
3. Confirm the project key is `JHarp199345_Thoth`, matching `sonar-project.properties`.
4. Create a SonarQube Cloud analysis token for this repository.
5. In GitHub, open **Thoth → Settings → Secrets and variables → Actions** and create the repository secret named `SONAR_TOKEN`. Paste the token there; never place it in a source file, shell history, or issue.

Once the secret exists, the `SonarQube Cloud analysis` workflow will scan pushes and pull requests on the macOS runner. Until then, it deliberately reports a skipped scan rather than failing the project.

## How we will use findings

- Treat each finding as a lead, not automatic truth.
- Keep false-positive decisions documented with a reason.
- Prioritize filesystem scope, symlink handling, local-data exposure, MCP boundaries, and unsafe execution paths.
- Do not make the Sonar quality gate merge-blocking until the first baseline is reviewed and the rules are calibrated for Thoth.

See [TESTING.md](TESTING.md) for Thoth's broader verification approach.
