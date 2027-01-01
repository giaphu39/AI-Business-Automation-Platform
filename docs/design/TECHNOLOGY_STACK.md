# Technology Stack V1

**Ngày:** 2027-01-01 · **Trạng thái:** baseline thiết kế P0, chưa triển khai. 17 UC, K1–K8 và gate nghiệm thu giữ nguyên theo đặc tả gốc.

## 1. Quyết định chính

- Phương án B: AI Business Automation Platform độc lập. ERPNext là hệ thống nghiệp vụ bên ngoài, thông qua REST adapter và MCP, không fork ERPNext làm core. ERPNext sở hữu business records/UI của nó; nền tảng sở hữu AI Workspace, workflow, approvals, governance, run state.
- Web-first: React SPA responsive; không xây lại UI quản trị kho, chứng từ, kế toán đã có trong ERP.
- Modular Monolith + Background Workers: backend một codebase, API và worker process riêng; MCP server modular theo domain, Mock ERP sandbox riêng. Chỉ tách service nếu có bằng chứng về scaling/isolation.
- Agent = Model + Harness. LangGraph cấp thấp cho graph/state; tự xây policy, typed tool contracts, verification, memory, budget và eval. Domain executor mặc định tất định, chỉ thêm LLM khi thật sự cần.
- P0 có thể khảo sát ERPNext sandbox khi được phép; P1 dùng Mock ERP trước; P2 adapter ERPNext sandbox và contract parity. Không yêu cầu ERPNext để chạy unit/eval mặc định.

## 2. Stack chọn cho V1

| Layer | Công nghệ | Lý do |
|---|---|---|
| Web | TypeScript, React, Vite | SPA dashboard, tách API, build static |
| UI | Tailwind CSS, shadcn/ui | Component tái sử dụng, accessibility |
| Routing/state | React Router, TanStack Query, Zustand | Server state tách UI state |
| Forms | React Hook Form, Zod | UX validation; backend vẫn là authority |
| Graph/chart | React Flow, Recharts | Workflow editor P2, KPI/run dashboard |
| Realtime | REST + SSE | Command qua REST, stream trạng thái từ server |
| Backend | Python, FastAPI, Pydantic v2 strict | Typed API, AI ecosystem |
| Persistence | SQLAlchemy 2, Alembic, PostgreSQL, pgvector | Transaction, migration, scoped retrieval |
| Agent | LangGraph, PostgreSQL checkpointer | Explicit graph, durable checkpoint, HITL |
| Model | Provider interface | Không khóa nhà cung cấp; quản lý usage/budget |
| Workflow | JSON DSL + strict validator + deterministic DAG runner | Immutable version, review, không sinh code thực thi |
| Jobs | Celery + Redis broker | Worker riêng, xử lý async |
| Scheduler | Celery Beat đánh thức dispatcher + PostgreSQL trigger registry | DB sở hữu lịch/receipt/version, Beat không là authority |
| MCP | Official MCP Python SDK, HTTPX, typed adapters | Tool contract chung, mock/ERPNext parity |
| Business systems | Mock ERP REST, ERPNext sandbox, Email/CRM adapters, Mailpit | Tận dụng nghiệp vụ có sẵn |
| Auth/security | JWT access/refresh, RBAC/ABAC, policy, approval, redaction | Server-side scope, deny-by-default |
| Python tooling | uv, Ruff, Pyright, Pytest | Lock dependencies, lint/type/test |
| JS tooling | Node LTS, npm lockfile, ESLint, TypeScript, Vitest khi cần, Playwright | Reproducible build, unit/E2E |
| Evaluation | Custom harness + fixtures/gold offline | F/H/E, state diff, oracle, trace evidence |
| Telemetry | OpenTelemetry SDK/Collector, structured JSON logs, Jaeger | Trace/span propagation, safe metadata |
| Metrics | Prometheus + Grafana; scoped run/cost UI từ DB | Bounded labels, governance |
| CI | GitHub Actions hosted runner | Lint/test/eval smoke/scan/build |
| Registry | GHCR | Image immutable digest/version |
| CD | Jenkins Controller + Agent riêng | Học pipeline/UI, staging, approval/rollback |
| Deploy | Docker Compose; Kubernetes + Helm P3 nếu cần | Local-first, mở rộng khi có bằng chứng |

Pin runtime, thư viện và image tương thích khi bootstrap; không cài tất cả cùng lúc (React Flow P2, Kubernetes P3). Không ghi version chưa kiểm chứng. Không hứa chi phí miễn phí tuyệt đối.

## 3. Source of truth

| System | Sở hữu |
|---|---|
| ERPNext / Mock ERP | Customer, SKU, stock, order, invoice, quotation nghiệp vụ |
| Platform PostgreSQL | Workspace/principal, run, checkpoint, effect receipt, workflow version, approvals, SOP/ACL, memory, audits, cost ledger |
| pgvector | Embedding scoped theo workspace/doc/version; similarity không thay ACL |
| Redis | Broker, cache, progress/rate limit tạm thời; không là canonical business state |
| Offline eval store | Fixture/gold/versioned result/evidence; runtime không truy cập gold |

At-least-once delivery: stable effect key, unique claim/receipt, post-condition và reconcile trước retry. Không hứa exactly-once cross-system.

## 4. Công nghệ hoãn / không chọn

| Công nghệ | Lý do |
|---|---|
| React Native / Expo | Web-first; mobile approval client khi có nhu cầu |
| Next.js | Chưa cần SSR/SEO cho workspace nội bộ |
| NestJS / Spring Boot | Không thêm backend runtime song song |
| CrewAI / AutoGen / agent thương mại | Không chồng orchestrator lên LangGraph hoặc thay harness |
| Temporal / Airflow | Chỉ xem lại nếu DAG/dispatch không đáp ứng workload |
| Kafka / Elasticsearch / vector DB riêng | Chưa có bằng chứng cần thiết |
| MLflow | Chưa cần model training/experiment platform riêng; custom eval/trace đủ cho baseline |
| Argo CD | Hoãn để học Jenkins; xem lại nếu chuyển GitOps |
| Terraform, Loki | Extension, không phải dependency MVP |
| Microservices/service mesh | Đo giới hạn modular monolith trước |

## 5. Chi phí model/runtime

- Provider/model/embedding chưa khóa: benchmark chất lượng theo UC, structured output, latency, token, quota, data policy và chi phí trên fixture. Không ghi giá chưa xác minh.
- Rule/deterministic route nếu đủ; model nhỏ khi có eval chứng minh, model mạnh cho ca phức tạp theo budget. Giới hạn attempts/steps/tokens/time/tool calls; concurrency cap. Không tự đổi model trong locked eval.
- Cache chỉ khi workspace/scope/model/prompt/data version đúng, TTL/invalidation rõ. Không cache approval/policy như luôn hợp lệ.
- Dev/CI mặc định fake model/connector; full live eval manual hoặc lịch có budget phê duyệt. Usage unknown không bằng zero. Tách phí LLM/embedding/tool/hạ tầng.
- Cost ledger, pricing snapshot, reservation/concurrency theo đặc tả chi tiết §6.7. Không tắt security/audit/gate để tiết kiệm.

## 6. ERPNext sandbox

- https://github.com/frappe/erpnext; Docker sandbox riêng https://github.com/frappe/frappe_docker; REST https://docs.frappe.io/framework/user/en/api/rest.
- P0 khảo sát nếu được phép: pin commit/image, xác minh module/DocType/API, phiên bản, license, tài khoản test. Không tự clone/cài/start trong phạm vi thiết kế. Demo không expose Internet hoặc dùng dữ liệu thật.
- P1 mock contract; P2 ERPNext parity, least-privilege service account, secrets server-side. ERPNext tự quản DB/dependencies, không buộc dùng PostgreSQL platform. Không direct ERP DB, không giả định HR/kế toán có đủ module mọi instance.

## 7. Quyết định còn mở trước triển khai

Provider/model/embedding, version pin, auth/token lifetime, queue topology, MCP transport/auth, retention config, workload/SLO, fixture business rule, ERPNext version/modules/license, deployment target. Chốt bằng ADR và test khi đến UC liên quan; không tự đổi 17 UC hoặc acceptance gate.

Xem [SYSTEM_ARCHITECTURE.md](SYSTEM_ARCHITECTURE.md) và [DESIGN_PATTERNS.md](DESIGN_PATTERNS.md).
