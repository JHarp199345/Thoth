#!/usr/bin/env python3
"""Thoth's local, pre-release MCP bridge.

This process speaks JSON-RPC over stdin/stdout. It never executes filesystem
changes: the only state it may create is a saved *preflight plan* when the
client explicitly calls preflight_move.
"""
from __future__ import annotations

import json
import os
from pathlib import Path
import subprocess
import sys
from typing import Any

ROOT = Path(__file__).resolve().parent.parent
BINARY = Path(os.environ.get("THOTH_BINARY", ROOT / ".build" / "debug" / "thoth"))
PROTOCOL_VERSION = "2025-06-18"

TOOLS = [
    {
        "name": "project_pulse",
        "description": "Read compact local project context: approved constitution, relevant plan records, capabilities, and safety boundary. Does not modify files.",
        "annotations": {"readOnlyHint": True, "destructiveHint": False},
        "inputSchema": {"type": "object", "properties": {"project_home": {"type": "string", "description": "Absolute local project folder."}}, "required": ["project_home"], "additionalProperties": False},
    },
    {
        "name": "suggest_constitution",
        "description": "Inspect one local project folder and return an editable organization-policy draft. Does not create, move, rename, or delete files.",
        "annotations": {"readOnlyHint": True, "destructiveHint": False},
        "inputSchema": {"type": "object", "properties": {"project_home": {"type": "string", "description": "Absolute local project folder."}}, "required": ["project_home"], "additionalProperties": False},
    },
    {
        "name": "preflight_move",
        "description": "Create a review-only preflight record for a proposed move. It never moves a file, but records the proposal in Thoth's Chronicle.",
        "annotations": {"readOnlyHint": False, "destructiveHint": False},
        "inputSchema": {"type": "object", "properties": {"source": {"type": "string"}, "destination": {"type": "string"}, "reason": {"type": "string"}}, "required": ["source", "destination", "reason"], "additionalProperties": False},
    },
    {
        "name": "chronicle_status",
        "description": "Read recent Thoth preflight/transaction records for a project. No project files are modified.",
        "annotations": {"readOnlyHint": True, "destructiveHint": False},
        "inputSchema": {"type": "object", "properties": {"project_home": {"type": "string", "description": "Absolute local project folder."}}, "required": ["project_home"], "additionalProperties": False},
    },
]


def response(request_id: Any, result: dict[str, Any]) -> dict[str, Any]:
    return {"jsonrpc": "2.0", "id": request_id, "result": result}


def error(request_id: Any, code: int, message: str) -> dict[str, Any]:
    return {"jsonrpc": "2.0", "id": request_id, "error": {"code": code, "message": message}}


def run_thoth(*arguments: str) -> str:
    if not BINARY.is_file():
        raise RuntimeError(f"Thoth executable not found at {BINARY}. Build Thoth before starting this MCP server.")
    completed = subprocess.run([str(BINARY), *arguments], capture_output=True, text=True, timeout=45, check=False)
    if completed.returncode != 0:
        raise RuntimeError(completed.stderr.strip() or "Thoth could not complete that request.")
    return completed.stdout


def tool_result(text: str, is_error: bool = False) -> dict[str, Any]:
    result: dict[str, Any] = {"content": [{"type": "text", "text": text}]}
    if is_error:
        result["isError"] = True
    return result


def call_tool(name: str, arguments: dict[str, Any]) -> dict[str, Any]:
    if name == "project_pulse":
        return tool_result(run_thoth("pulse", require(arguments, "project_home")))
    if name == "suggest_constitution":
        return tool_result(run_thoth("suggest-constitution", require(arguments, "project_home")))
    if name == "chronicle_status":
        pulse = json.loads(run_thoth("pulse", require(arguments, "project_home")))
        return tool_result(json.dumps({"projectHome": pulse["projectHome"], "recentTransactions": pulse["recentTransactions"], "safetyBoundary": pulse["safetyBoundary"]}, indent=2))
    if name == "preflight_move":
        return tool_result(run_thoth("preflight", require(arguments, "source"), require(arguments, "destination"), require(arguments, "reason")))
    raise ValueError(f"Unknown Thoth tool: {name}")


def require(arguments: dict[str, Any], key: str) -> str:
    value = arguments.get(key)
    if not isinstance(value, str) or not value.strip():
        raise ValueError(f"{key} must be a non-empty string.")
    return value


def handle(request: dict[str, Any]) -> dict[str, Any] | None:
    method = request.get("method")
    request_id = request.get("id")
    if method == "notifications/initialized":
        return None
    if method == "ping":
        return response(request_id, {})
    if method == "initialize":
        return response(request_id, {"protocolVersion": PROTOCOL_VERSION, "capabilities": {"tools": {}}, "serverInfo": {"name": "thoth", "version": "0.1.0-pre"}, "instructions": "Thoth provides local project-policy facts and review-only proposals. It cannot execute filesystem changes."})
    if method == "tools/list":
        return response(request_id, {"tools": TOOLS})
    if method == "tools/call":
        try:
            params = request.get("params", {})
            return response(request_id, call_tool(params.get("name", ""), params.get("arguments", {})))
        except (RuntimeError, ValueError, subprocess.TimeoutExpired, json.JSONDecodeError) as exc:
            return response(request_id, tool_result(str(exc), is_error=True))
    return error(request_id, -32601, f"Method not found: {method}")


for line in sys.stdin:
    try:
        message = json.loads(line)
        answer = handle(message)
        if answer is not None:
            print(json.dumps(answer), flush=True)
    except json.JSONDecodeError:
        print(json.dumps(error(None, -32700, "Parse error")), flush=True)
    except Exception as exc:  # Keep protocol failures on stdout as JSON, never a traceback.
        print(json.dumps(error(None, -32603, str(exc))), flush=True)
