# AGENTS.md

## Project mission and current stage

Independent AI platform for SME operations, not an ERP replacement. Agent = Model + Harness. V1 is web-first React/TypeScript, Python/FastAPI, LangGraph supervisor, deterministic DSL/DAG, Celery/Redis, PostgreSQL/pgvector, MCP-first typed adapters. Mock ERP P1, ERPNext sandbox P2, separate external ERP; do not fork/rebuild ERP. GitHub Actions CI, GHCR, Jenkins CD, Compose first. Current stage P0 design, no code/dependencies/services until implementation is explicitly requested. Preserve 17 UC and harness K1–K8; do not claim production readiness or UC PASS from design alone.

## Sources of truth and reading budget

For each **project implementation/design task**, first orient to the original overall specification (product overview and relevant headings/sections; reuse unchanged context already read). Check detailed requirements for the target UC and its shared contracts/gates. Do not reread entire files if only a relevant section is needed. For a trivial rename, typo or chat-only task, read only what is necessary; do not treat this as permission to skip requirements when behavior changes.

| File in docs/design/ | Read when |
|---|---|
| AI_Business_Automation_Platform_Specification.md | Original product intent, scope and overview; start with §1–3 and relevant UC/section |
| AI_Business_Automation_Platform_Detailed_Requirements_v1.md | Normative technical/acceptance contract: §3 harness map, §4 target UC, §5 shared harness, §6 telemetry, §8 eval, §9 release gate as applicable |
| SYSTEM_ARCHITECTURE.md | Module boundaries, runtime, state, integration, security, deployment design |
| TECHNOLOGY_STACK.md | Stack/dependency/version decisions and alternatives |
| DESIGN_PATTERNS.md | Implementation examples, pattern selection, business and clean code review |

Source priority: latest explicit project-owner direction → original specs for scope and detailed requirements for safety/acceptance → V1 design docs for implementation choices → README summary → existing code. Do not silently weaken a gate or modify original specs; flag contradictions, get decision when required. The V1 docs refine open technology choices, not the requirements. For architectural changes add a concise decision/ADR only when meaningful.

## Cost-efficient work protocol

1. Identify requested objective, affected UC/phase/K, explicit scope and acceptance. For substantial tasks give short plan; ask only when missing choice would materially change scope, risk, cost or design.
2. Inspect repo status and target paths; preserve unrelated edits. List/search filenames, symbols, headings and narrow ranges before reading full files. Use README/design index, then relevant section and minimal related implementation/test callers. Do not dump whole repo, generated artifacts, node_modules, virtualenv, logs, DB/ERP source or unrelated docs. Do not scan secret files, gold or external projects unless explicitly needed and authorized.
3. Reuse facts/results already obtained; read again only to check changes or missing context. No repeated broad searches/tool calls, speculative rewrites, unrelated refactors or gratuitous dependencies. Prefer deterministic tooling, local tests and simple solutions; delegate/parallelize only if explicitly allowed and useful (avoid duplicated context/work).
4. Implement smallest cohesive change that meets requirements; avoid premature abstraction/microservices. Choose established patterns from DESIGN_PATTERNS.md for the actual problem only. No copy/paste code or duplicate source-of-truth contracts.
5. Run cheap targeted lint/type/unit tests first, then impacted integration/contract/security/eval suites as required. Full release gate mandatory before release; do not reduce test coverage or skip safety to save cost. Default to mock LLM/ERP, synthetic fixtures; paid live eval/provisioning/long jobs only when authorized and budget known. Stop/report blocker rather than loop indefinitely on same error.
6. Summarize changed paths, design/assumptions, test commands/results, unresolved risks/untested gates and next step concisely. Update affected docs/contracts only. Never fabricate tests, spans, performance, cost or implementation claims.

## Engineering rules

- Clean/hexagonal boundaries: API → application use case → domain ports; infrastructure implements adapters, composition root injects them. Domain logic independent of DB/web/LLM framework where practical. Use SOLID, DRY, KISS, YAGNI pragmatically; typed contracts, consistent naming, cohesive functions/modules, no global mutable tenant state, no circular dependencies, no magic numbers. Comments explain WHY. Follow existing code style and contract rather than unnecessary rewrites.
- Patterns by need: Adapter/Strategy/Registry for connectors/models/tools, DI, Repository/UoW for scoped data, Supervisor for agent, State Machine for run/approval/effect, Outbox + idempotent consumer for async commands, policy chain for auth, bounded retry/reconciliation, immutable version + DAG for publish. Do not implement illustrative patterns verbatim without actual UC requirements/test.
- Enterprise correctness: identify owner/source of each data field. ERP remains business master; platform PostgreSQL canonical run/approval/ledger/checkpoint state, Redis temporary broker/cache. Use Decimal/minor units and explicit currency/rounding, UTC + workspace timezone, quantity/UOM/price/document state validations; missing inputs clarify. Model output/draft != verified external effect.
- Strict server-side auth, workspace/tenant scoping for every access, RBAC/ABAC, typed tool/adapter schemas, approval bound to resource/action/hash/version/actor/expiry, recheck at effect. Model cannot approve/publish or supply authority. No arbitrary shell/SQL/script/manipulation, real payment/signing or unauthorized business writes. Use only registered tools and synthetic sandbox data by default.
- For async/LLM: boundaries, budget caps, timeouts, bounded retries, durable checkpoint/outbox as relevant, stable effect key, read-back/reconcile unknown effect; never blind retry or promise exactly-once across systems. Prefer deterministic rule/executor first; use model only if necessary. Never keep worker/span open waiting human approval. No irreversible compensation without separate permission.
- Security/telemetry follow original detailed §5–6: scrub BEFORE sink, stable event codes, safe error, run→trace mapping/segment root/attempt spans, audit every attempt (unsampled), required audit intent before privileged effect, unknown usage not zero, versioned pricing. No raw PII/secrets/prompts/tool payload, no high-cardinality identity metric labels. Fail closed where required. Never weaken gate to optimize latency/cost.
- Eval/test gold separate from runtime. Implement target F/H/E + common security/telemetry; test negatives/tenant/replay/fault and actual effect/state. Record real numerators/denominators, required evidence and limitations. Do not use LLM for deterministic oracle. Never fabricate PASS.
- No dependency install, clone ERPNext, Docker start, provisioning, paid operation, unrelated file deletion or other scope-changing action without task authorization. Verify official/version/license when choosing dependency, pin lockfile; avoid duplicating libraries. No secrets in version control. Do not expose sandbox/public credentials.

## Definition of Done

Requested scope complete, correct design/contract and UC mapping, required tests/evidence actually run and reportable (or explicitly not yet run with reason), relevant docs updated, no unrelated changes. Use detailed spec and DESIGN_PATTERNS.md review checklist. Do not mark release/UC complete where required gate is missing.
