# AGENTS.md

## Project context

AI Business Automation Platform is an independent Agentic AI project for SME operations. The repository is currently in P0 scaffold/design only.

## Sources of truth

- docs/design/AI_Business_Automation_Platform_Specification.md — product scope and architecture.
- docs/design/AI_Business_Automation_Platform_Detailed_Requirements_v1.md — technical contracts, use-case acceptance criteria, harness coverage, observability, evaluation and release gates.
- If requirements conflict, use the detailed requirements for technical acceptance and flag conflicting design decisions before changing them.

## Working rules

- Do not implement code, install dependencies, start services or provision infrastructure until the project owner requests implementation.
- Work within the requested scope; do not expand use cases, change source specifications, or remove existing files without explicit authorization.
- When implementation is authorized, identify the target UC, phase, harness coverage and acceptance criteria before making changes.
- Enforce tenant isolation, server-side authorization, typed tool contracts, approval requirements, bounded retries, idempotency and verification.
- Use mock or sandbox business systems and synthetic data by default. Never commit secrets, raw sensitive telemetry or real business data without authorization.
- Keep evaluation gold separate from runtime. Report actual test results and limitations; never fabricate evidence.
- Follow the detailed specification for structured logs, trace/span schema, redaction, audit and cost accounting.
- Update README and relevant design/evaluation documentation when implementation changes the documented behavior.
