# System Architecture V1 — Independent AI Platform

**Ngày:** 2027-01-01 · **Trạng thái:** thiết kế P0, chưa triển khai. Baseline [TECHNOLOGY_STACK.md](TECHNOLOGY_STACK.md). Nghiệp vụ và gate theo hai đặc tả gốc; tài liệu này bổ sung HOW, không thay WHY/WHAT/acceptance.

## 1. Ranh giới sản phẩm

```mermaid
flowchart LR
    U[SME Users / Managers] --> W[React AI Workspace]
    W --> A[FastAPI Platform]
    A --> H[Agent Harness / Workflow Engine]
    H --> G[MCP Gateway]
    G --> M[Domain MCP Server]
    M --> C[Connector Adapters]
    C --> MOCK[Mock ERP - P1]
    C --> ERP[ERPNext Sandbox - P2]
    C --> MAIL[Mailpit / Email / CRM]
    H --> DB[(Platform PostgreSQL)]
    U -. Existing business UI .-> ERP
```

Phương án B: AI Workspace độc lập cho chat, RAG, workflow, approval, run/cost/trace, connector admin. ERPNext sở hữu UI/DB nghiệp vụ riêng; không fork, không embed source, không direct ERP DB. Canonical contract độc lập ERP schema; mapping do adapter thực hiện. Chỉ sandbox/synthetic data, draft và email test allowlisted theo policy; không chuyển tiền, ký số, shell/SQL/script tùy ý, bulk delete, tự cấp quyền/cross tenant. Role từ principal server-side, không lấy từ prompt.

## 2. Logical architecture

```mermaid
flowchart TD
    WEB[React REST / SSE] --> API[FastAPI]
    TR[Scheduler / Signed Webhook] --> IN[Trigger Ingress]
    API --> APP[Auth / Workspace / Application Use Cases]
    IN --> APP
    APP --> REG[Run Registry + Transactional Outbox]
    REG --> DISP[Dispatcher]
    DISP --> Q[(Redis / Celery Broker)]
    Q --> WORK[Worker Execute / Resume]
    WORK --> R[Intent / Risk Router]
    R --> RAG[RAG with ACL]
    R --> AG[LangGraph Supervisor]
    R --> WD[Workflow Designer]
    WD --> V[Validate / Dry-run / Publish]
    WORK --> DAG[Deterministic DAG Runner]
    AG --> EX[Domain Executors / Skills]
    DAG --> EX
    EX --> P[Policy / Budget / HITL]
    P --> GW[Typed MCP Gateway]
    GW --> MCP[Modular MCP Server]
    MCP --> AD[Mock ERP / ERPNext / Email / CRM Adapters]
    AD --> VER[Effect / Result Verification]
    RAG --> VER
    VER --> OUT[Run Result / State / Evidence]
    APP --> DB[(PostgreSQL + pgvector)]
    REG --> DB
    AG --> DB
    DAG --> DB
    P --> DB
    OUT --> DB
    API -. telemetry .-> OT[OTel / Logs / Metrics / Audit]
    WORK -. telemetry .-> OT
    GW -. telemetry .-> OT
    MCP -. telemetry .-> OT
```

| Module | Responsibility | Không làm |
|---|---|---|
| Frontend | UI, form/graph, status, approve request | Final auth/validation/cost authority |
| API | Auth, workspace, schemas, REST/SSE | Agent loop dài, trực tiếp ERP từ controller |
| Application | Use case, transaction, run/command lifecycle | ERP/provider SDK cụ thể |
| Agents | Router, supervisor, model gateway, graph state/plan | Self-approval, raw DB/HTTP/shell tool |
| Domain executors/skills | Typed nghiệp vụ, deterministic logic, bounded AI khi cần | Cấp quyền/giữ secret connector |
| Workflow | DSL, validator, immutable registry, DAG, trigger | Execute arbitrary script/LLM tự publish |
| Memory/RAG | Scoped session/context/compaction, retrieval + ACL/citation | Runtime gold, role do model suy diễn |
| Policies/approvals | Risk/auth/budget/approval decisions | Bypass policy khi đã approve |
| MCP/tools | Registered contract, trusted context, audit, scoped dispatch | Tin model payload làm identity |
| Integration | Mapping, timeout, safe error, API adapter | Business orchestration |
| Telemetry | Redaction, spans, logs, metrics, cost/audit | Raw sensitive payload, canonical business state |
| Eval | Offline fixtures/gold, assertions/report | Import vào runtime agent |

Dependency direction: frontend → API contract → application → domain ports; infrastructure implements ports, composition root injects concrete adapter. Domain thuần không import FastAPI/LangGraph/Celery/ORM/provider SDK. Không ép tầng riêng cho CRUD đơn giản; tách khi có invariant thật. Không circular imports.

## 3. Deployment và code map

Modular monolith backend codebase, API và Celery worker process riêng; dispatcher/scheduler process khi cần. Một MCP server modular riêng trong Compose để kiểm chứng protocol boundary; mock ERP sandbox riêng. ERPNext project/service độc lập, có dependencies/DB riêng. Platform PostgreSQL, Redis; mock DB/schema/credentials tách; worker không đọc gold.

| Current path | Trách nhiệm khi triển khai |
|---|---|
| frontend/ | src/app, features/{chat,workflows,approvals,runs,admin}, shared UI/API |
| backend/api/ | Routes, auth dependencies, schema, SSE |
| backend/agents/ | Router, supervisor, model gateway, domain executors, gateway port |
| backend/workflows/ | DSL, validation, registry, DAG, trigger/dispatch |
| backend/memory/ | Session, checkpoints, context; retrieval component |
| backend/approvals/ | Request/decision service, transition |
| policies/ | Versioned policy definitions; evaluator trong backend |
| skills/ | Versioned typed skill/template contracts, không arbitrary script |
| mcp-servers/ | MCP entrypoint & tool registration/dispatch |
| integrations/{mock_erp,erpnext,email,crm}/ | Connector adapter/canonical mapping |
| tests/ | Unit, contract, integration, security, E2E, fault |
| evals/ | Offline datasets/gold, runners, reports |
| infrastructure/ | Docker, Kubernetes; Jenkins/monitoring khi cần |
| docs/design/ | Specs, architecture, stack, patterns |

Bổ sung backend/application, domain, persistence, security, observability, retrieval, workers khi UC cần, không tạo thư mục vô nghĩa. mcp-servers là deploy path, không Python import tên chứa dấu gạch ngang. API/worker chia sẻ application services.

## 4. Runtime orchestration

### 4.1 Agent request (UC-01/05/11/15)

```mermaid
sequenceDiagram
    participant U as UI
    participant A as API
    participant P as PostgreSQL
    participant D as Dispatcher
    participant W as Worker
    participant G as LangGraph
    participant T as Gateway / MCP
    U->>A: Submit request
    A->>A: Auth / workspace / schema
    A->>P: Commit run + outbox
    A-->>U: 202 + run_id
    D->>P: Claim pending outbox
    D->>W: Deliver run ref via broker
    W->>P: Claim run state / lease
    W->>G: Execute bounded graph
    G->>T: Typed action after policy + budget
    T-->>G: Normalized result / receipt
    G->>P: Checkpoint / verified result
    W->>P: Persist lifecycle event
    U->>A: Authorized SSE / status
    A-->>U: Progress / result
```

- Run + outbox transaction; dispatcher claims and publishes, records dispatch. Crash after publish can redeliver; idempotent consumer + unique claim/lease/version mandatory. No DB transaction held across LLM/network call. Queue payload opaque refs, not authority or raw payload.
- UI gets 202, SSE with scoped auth and reconnect cursor or REST status fallback. No token in URL; run_id is not permission.
- Rule routing when unambiguous, structured bounded LLM routing/plan only when needed. Validate dependencies/risk, clarify missing input. Fan-out independent reads with cap; side effects sequenced/explicit claims. Domain executors deterministic first; no free agent-to-agent loops. Model gateway approved provider/model/prompt/limits/usage accounting.
- Conversation thread separate from run/effect identity; checkpoint namespace workspace + correct session/thread/run; conflicting concurrent resume prevented by version/lease. State diff/effect verification, not model claim, defines success.

### 4.2 HITL, state, recovery (UC-09/13/15)

```mermaid
stateDiagram-v2
    [*] --> queued
    queued --> running
    running --> waiting_approval
    waiting_approval --> running: Approved + revalidated
    running --> waiting_input
    waiting_input --> running: Valid input
    running --> retry_scheduled
    retry_scheduled --> running
    running --> succeeded
    running --> partial
    running --> failed
    running --> denied
    running --> canceled
    running --> manual_review
    waiting_approval --> denied: Reject / deny
    waiting_approval --> canceled: Cancel
```

Diagram highlights paths; canonical full state rules original detail §2.3 and UC-13/15. Terminal never returns running; retry terminal = new run + parent_run_id; resume nonterminal same run_id.

- Risky action creates approval bound to workspace/authorized actor/action/resource/version/hash/expiry, saves checkpoint, releases worker; close segment paused. Human decides through API; durable outbox resume. Reject/expire/cancel not execute. Gateway and MCP revalidate scope/policy/approval at effect boundary; audit intent must persist before privileged write/send or fail closed.
- Stable effect key for logical intention (not attempt), unique claim/receipt; use external idempotency only if actually supported. Timeout after send = unknown; reconcile/read-back before retry. If uncertain -> manual_review. No claim exactly-once cross-system.
- Step attempt separate from run and effect state. Bounded transient retry/backoff/jitter, not denied/schema/business errors. Compensation is distinct authorized action, not guaranteed undo of an email/ERP effect.

### 4.3 Workflow (UC-12/13/14, UC-06)

```mermaid
flowchart LR
    N[Natural language / form] --> L[LLM JSON DSL draft]
    L --> V[Schema / DAG / semantic / policy validation]
    V --> S[Dry-run effect stubs]
    S --> A[Human approval]
    A --> R[Immutable published version + hash]
    T[Schedule / Signed event] --> E[Trigger receipt pins version]
    R --> E
    E --> Q[Run + outbox]
    Q --> D[Deterministic DAG runner]
    D --> G[Same typed gateway]
    G --> C[Verification / Audit]
```

- DSL version, trigger, node/dependency/type refs, typed values, bounded condition operators, risk, retry/timeout and approvals. Reject cycle, unknown tool/ref, unbound vars, unsafe action/schedule, arbitrary code. Dry-run zero real effects; publish human-authorized immutable hash/version. Editing creates new draft.
- Celery Beat awakens dispatcher querying durable registry; DB claim/lock receipts and next occurrence. Define missed-fire, timezone/DST, bounded catch-up/concurrency before P2. No unlimited timers from prompt. P1 only limited approved report schedule (UC-06).
- Webhook signature/timestamp/replay, server-side workspace mapping, unique trigger receipt. Published graph runs deterministically; model node only if permitted by contract/budget.

## 5. Enterprise contracts and data

Canonical entities from original detail §2.3. Opaque IDs, external type/id mapping, workspace context explicit in repository/query/tool/retrieval. ERP owns business record, platform owns execution state. SOP version/effective_date/ACL/provenance. Store UTC, display workspace timezone; Decimal or integer minor units + ISO currency/rounding. Verify stock/UOM/price validity/quantity/document state/role. Do not invent missing facts, confuse draft with posted record or use LLM as arithmetic authority.

Illustrative REST: POST /runs, GET /runs/{id}, GET /runs/{id}/events, approval decisions, workflow draft/validate/dry-run/publish, connector admin/test. These are not implemented contracts. Errors typed safe code/message + correlation + retryability. API/schema/db/threat model receive focused docs before relevant implementation.

MCP: versioned registered tool, schema, read/draft/write class, scope/risk/approval, timeout, idempotency, audit, post-condition. Gateway deny-by-default; MCP server independently validates authenticated service/authorization context; no model role/workspace/arbitrary URL. Adapter normalize responses/errors; parity on same fixture. Transport/auth details before P1.

## 6. Security, telemetry, cost

Canonical detail §5–6, UC-09/17. Shared sanitization before any sink/export; no raw prompt/completion/RAG chunks, PII, secret, SQL or full tool payload, raw exception. State separate from telemetry, scoped access.

| Signal | Design |
|---|---|
| Log | JSON fixed event_code/message; UTC, service/env/release/severity/status/correlation, run/trace/span refs |
| Trace | run_id maps to trace IDs; root per segment; W3C validated context across queue/MCP, parent/child or link |
| Span | Stable operation name, node/step/attempt, duration monotonic within process, status/error code, safe attrs; close on deny/timeout/error/paused |
| Audit | Append-only actor/action/resource/decision/outcome/refs; every tool attempt, intent before effect, outcome after; unsampled |
| Metrics | bounded labels, active/wall/queue/HITL latency, reliability/retry/dedup/budget; no high-cardinality user/workspace/run IDs |
| Cost | Unique per model call/attempt, provider usage preferred, pricing version/snapshot, Decimal/currency, unknown != zero; reservation with concurrency |

Implement full original §6.3 spans when operation occurs: api/run, queue, agent route/delegate, model/repair, RAG, policy/budget, MCP/adapter, DSL/workflow, approval, checkpoint, effect/reconciliation, result/citation, audit. No span open through long HITL, wait metric separate. Error/deny/retry instrumented; eval unsampled. Retention per original §6.5 pending approved change; audit/cost unsampled. If telemetry degraded report missing evidence; privileged actions fail closed when required audit intent cannot persist. UI timeline/cost known/unknown/audit access by scope.

## 7. DevOps / LLMOps architecture

```mermaid
flowchart LR
    PR[Push / PR] --> CI[GitHub Actions CI]
    CI --> G[Lint / Type / Tests / Scan / Eval smoke]
    G --> B[Build verified images]
    B --> R[GHCR immutable digest]
    R --> J[Jenkins trusted CD]
    J --> S[Staging Compose]
    S --> T[Smoke / E2E / Health]
    T --> A[Manual release approval]
    A --> K[Production-like Kubernetes / Helm optional P3]
    K --> M[Monitor / Rollback / Restore]
```

- GitHub Actions hosted runner PR/CI; fake model/connector and isolated fixture by default. Publish only trusted branch/release after gate. Full paid eval explicit approved budget/config. Store scrubbed artifacts, not gold in runtime.
- Jenkins Controller persistent local/dedicated host Docker volume, restricted access; Agent separate, not ephemeral GitHub hosted controller. Manual release initially; later authenticated trigger. Deploy exact verified digest, never rebuild different artifact; no deployment credentials or privileged self-hosted execution in untrusted fork PR.
- Compose local/staging: API/frontend/worker/Redis/Postgres/dispatcher/mock/MCP/optional telemetry. ERPNext separate optional sandbox. Private network, secret injection, health/readiness, pinned images.
- P3 Kubernetes/Helm if needed: resources/probes/least privilege, migration+backup+rollback. Image rollback does not undo schema or external effects. No cloud provisioning/SLA claim yet.

## 8. Traceability and delivery

| Phase | UC | Evidence |
|---|---|---|
| P0 | Design only | Contract, seed/threat plan, MCP/trace schema; no UC PASS |
| P1 | 01,02,05,06,07,09,11,15,17 | K1–K8 core, mock MCP, F/H/E, security, Compose smoke, trace/cost |
| P2 | 12,13,14,16 + upgrade 05/17 | ERPNext parity, 3 E2E workflows, immutable publish, replay/concurrency |
| P3 | 03,04,08,10 | All 17 UC gates, fault/load/restore, security review, production-like infra |
| P4 | Product extensions | Repeated onboarding, UX, validated need |

K1 model gateway/supervisor; K2 tool/skill/adapter; K3 RAG/ACL/citation; K4 memory/checkpoint/compaction; K5 graph/DAG/trigger/HITL; K6 delegation/MCP; K7 verification/eval/recovery; K8 policy/security/telemetry/cost. Common security/observability constraints apply to all. Original acceptance thresholds unchanged. Minimum happy + negative/fault trace per UC, case→run→trace→report mapping. Next P0 contracts/data/auth/threat/fixture plan before implementation authorization. See [DESIGN_PATTERNS.md](DESIGN_PATTERNS.md).
