"""P0 checks for the repository and training fixture; not UC acceptance tests."""
from __future__ import annotations

import json
import re
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
DOCS = (
    "README.md",
    "AGENTS.md",
    "docs/design/AI_Business_Automation_Platform_Specification.md",
    "docs/design/AI_Business_Automation_Platform_Detailed_Requirements_v1.md",
    "docs/design/TECHNOLOGY_STACK.md",
    "docs/design/SYSTEM_ARCHITECTURE.md",
    "docs/design/DESIGN_PATTERNS.md",
    "docs/guide/CI_CD_LAB.md",
)
REQUIRED = DOCS + (
    ".github/workflows/ci.yml",
    ".github/pull_request_template.md",
    ".github/ISSUE_TEMPLATE/bug_report.md",
    ".github/ISSUE_TEMPLATE/feature_request.md",
    ".github/ISSUE_TEMPLATE/technical_task.md",
    ".github/ISSUE_TEMPLATE/config.yml",
    ".gitignore",
    ".gitattributes",
    "Jenkinsfile",
    "infrastructure/jenkins/compose.yml",
    "infrastructure/jenkins/Dockerfile.agent",
    "infrastructure/jenkins/.env.example",
    "infrastructure/jenkins/lab-release.sh",
    "infrastructure/ci/training-image/Dockerfile",
    "infrastructure/ci/training-image/index.html",
    "infrastructure/ci/training-image/healthz",
)


def main() -> None:
    for name in REQUIRED:
        path = ROOT / name
        if not path.is_file() or not path.read_text(encoding="utf-8").strip():
            raise SystemExit(f"Missing or empty required file: {name}")
    for name in ("README.md", "docs/guide/CI_CD_LAB.md"):
        path = ROOT / name
        for target in re.findall(r"\]\(([^)]+\.md)(?:#[^)]+)?\)", path.read_text(encoding="utf-8")):
            if "://" not in target and not (path.parent / target).is_file():
                raise SystemExit(f"Broken documentation link: {name} -> {target}")
    health = json.loads((ROOT / "infrastructure/ci/training-image/healthz").read_text(encoding="utf-8"))
    if health != {"status": "ok", "scope": "ci-cd-training-fixture"}:
        raise SystemExit("Training fixture health contract mismatch")
    print(f"PASS: {len(REQUIRED)} non-empty required files, selected Markdown links, training health contract.")
    print("Scope: P0 foundation only; no UC, harness, or application security gate executed.")


if __name__ == "__main__":
    main()
