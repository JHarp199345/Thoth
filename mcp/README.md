# Thoth MCP bridge (pre-release)

The bridge exposes only review-oriented local tools. It uses standard input/output, so an MCP-capable host starts it as a child process.

```json
{
  "mcpServers": {
    "thoth": {
      "command": "python3",
      "args": ["/Users/jesseharper/Documents/Workshop/Thoth/mcp/thoth_mcp.py"]
    }
  }
}
```

Available tools:

- `project_pulse` — compact project facts and its approved organization policy.
- `suggest_constitution` — read-only policy draft for a selected project folder.
- `chronicle_status` — relevant planning/preflight records.
- `preflight_move` — saves a review-only proposal record; never moves a file.

The server binds no network port and never provides an execution, delete, rename, refactor, or shell-command tool.
