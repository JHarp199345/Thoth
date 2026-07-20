from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import json
import os
import subprocess
import uuid
from datetime import datetime, timezone
from urllib.parse import urlparse

ROOT = Path(__file__).resolve().parent
STORE = Path(os.environ.get("THOTH_APP_SUPPORT", Path.home() / "Library" / "Application Support" / "Thoth"))
THOTH_BINARY = ROOT.parent / ".build" / "debug" / "thoth"


class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(ROOT), **kwargs)

    def do_GET(self):
        if urlparse(self.path).path == "/api/constitutions":
            policies = []
            for file in sorted((STORE / "constitutions").glob("*.json"), reverse=True):
                try:
                    policy = json.loads(file.read_text())
                    policies.append({key: policy.get(key) for key in ("id", "createdAt", "projectHome", "archetype")})
                except (OSError, json.JSONDecodeError):
                    continue
            body = json.dumps({"constitutions": policies}).encode()
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return
        return super().do_GET()

    def do_POST(self):
        endpoint = urlparse(self.path).path
        if endpoint not in ("/api/suggest-constitution", "/api/constitutions"):
            self.send_error(404)
            return
        try:
            length = int(self.headers.get("Content-Length", "0"))
            if length <= 0 or length > 16_384:
                raise ValueError("Invalid request size.")
            payload = json.loads(self.rfile.read(length))
            if endpoint == "/api/constitutions":
                self.save_constitution(payload)
                return
            requested_path = payload.get("path")
            if not isinstance(requested_path, str) or not requested_path.strip():
                raise ValueError("Choose a project folder first.")
            project = Path(requested_path).expanduser().resolve(strict=True)
            if not project.is_dir():
                raise ValueError("That path is not a folder.")
            if not THOTH_BINARY.is_file():
                raise RuntimeError("Build Thoth before using the local suggestion bridge.")
            result = subprocess.run(
                [str(THOTH_BINARY), "suggest-constitution", str(project)],
                capture_output=True, text=True, timeout=20, check=False
            )
            if result.returncode != 0:
                raise RuntimeError(result.stderr.strip() or "Thoth could not inspect that folder.")
            self.send_json(200, json.loads(result.stdout))
        except (OSError, ValueError, json.JSONDecodeError, subprocess.TimeoutExpired) as error:
            self.send_json(400, {"error": str(error)})

    def save_constitution(self, policy):
        if not isinstance(policy, dict):
            raise ValueError("Invalid policy draft.")
        home = Path(policy.get("projectHome", "")).expanduser().resolve(strict=True)
        if not home.is_dir():
            raise ValueError("The project home must be an existing folder.")
        archetypes = {"software", "researchReporting", "creativeMedia", "personalRecords", "clientWork", "unstructuredInbox", "custom"}
        if policy.get("archetype") not in archetypes:
            raise ValueError("Choose a valid project type.")
        fields = ("rawInputPaths", "workingPaths", "outputPaths", "archivePaths", "protectedPaths", "referencePreservationNotes", "suggestionInstructions")
        clean = {"id": str(uuid.uuid4()), "createdAt": datetime.now(timezone.utc).isoformat().replace("+00:00", "Z"), "projectHome": str(home), "archetype": policy["archetype"]}
        for field in fields:
            values = policy.get(field, [])
            if not isinstance(values, list) or not all(isinstance(value, str) and len(value) <= 500 for value in values):
                raise ValueError(f"{field} must be a short list of text entries.")
            if field.endswith("Paths"):
                if any(Path(value).is_absolute() or ".." in Path(value).parts for value in values):
                    raise ValueError("Policy paths must stay inside the project and cannot use ..")
            clean[field] = [value.strip() for value in values if value.strip()]
        naming = policy.get("namingConvention")
        if naming is not None and (not isinstance(naming, str) or len(naming) > 500):
            raise ValueError("The naming convention is too long.")
        clean["namingConvention"] = naming.strip() if isinstance(naming, str) and naming.strip() else None
        destination = STORE / "constitutions" / f"{clean['id']}.json"
        destination.write_text(json.dumps(clean, indent=2, sort_keys=True))
        self.send_json(201, {"constitution": {key: clean[key] for key in ("id", "projectHome", "archetype", "createdAt")}})

    def send_json(self, status, body):
        data = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


ThreadingHTTPServer(("127.0.0.1", 4173), Handler).serve_forever()
