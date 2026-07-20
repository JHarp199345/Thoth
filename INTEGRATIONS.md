# Thoth integration contract (pre-release)

Thoth is designed to be used through its native app **or** by local agents. The command-line interface is the first stable integration surface; it returns compact JSON and never changes project files.

## Read-only agent workflow

1. Ask for a project pulse:

```sh
thoth pulse /path/to/project
```

The pulse includes the approved constitution (if one exists), relevant planned transactions, a capability list, and Thoth's current safety boundary.

2. If no constitution exists, request a draft:

```sh
thoth suggest-constitution /path/to/project
```

3. An agent may discuss the draft with the user and suggest edits. It must not claim that a policy or file change occurred unless Thoth's Chronicle records it.

4. Any eventual move must begin with `thoth preflight`; this release has **no execution command**.

## Compatibility approach

- **Ollama:** Thoth has a narrow local planner client today.
- **LM Studio:** use its OpenAI-compatible or native local API; Thoth should add a provider adapter, not an LM Studio-specific workflow.
- **Hermes, Codex, Claude Code, Odysseus:** expose this contract through a future local MCP server. Each agent can request `project_pulse`, `suggest_constitution`, and `preflight_move`; Thoth stays the policy and audit authority.

## Privacy boundary

The integration surface binds to localhost and carries only the requested project context. The local planner receives only the current policy draft and text the user explicitly enters; it does not receive whole-folder contents automatically.
