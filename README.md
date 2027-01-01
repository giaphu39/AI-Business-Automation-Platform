# AI Business Automation Platform

> Agentic AI for SME Operations — ERP Integration, Natural-language Workflow Builder and Governed Automation.

**Trạng thái: P0 — Khởi tạo cấu trúc dự án và đặc tả (chưa có code, chưa chạy hoặc nghiệm thu use case).**

## 1. Giới thiệu

AI Business Automation Platform là dự án cá nhân nhằm xây dựng nền tảng AI hỗ trợ các doanh nghiệp vừa và nhỏ (SME) kết nối hệ thống nghiệp vụ và tự động hóa công việc bằng ngôn ngữ tự nhiên. Người dùng có thể giao việc bằng tiếng Việt, hỏi đáp theo tài liệu nội bộ, yêu cầu agent tra cứu dữ liệu, tạo đề xuất và thiết kế workflow có thể chạy theo lịch hoặc sự kiện.

Nền tảng không thay thế ERP, CRM hay hệ thống quản lý nghiệp vụ hiện hữu. Thay vào đó, nó đóng vai trò lớp điều phối thông minh, kết nối các hệ thống thông qua API và MCP. Mục tiêu là tạo một giải pháp có khả năng tái sử dụng, tùy chỉnh và triển khai cho nhiều doanh nghiệp.

## 2. Năng lực sản phẩm dự kiến

| Năng lực | Mô tả |
| --- | --- |
| Knowledge | Hỏi đáp SOP, tri thức nội bộ bằng RAG có citation và ACL. |
| Action | Tra cứu khách hàng, kho, đơn hàng; tạo bản nháp báo giá, email và ticket. |
| Orchestration | Phân công, điều phối và kiểm chứng tác vụ đa miền nghiệp vụ. |
| Automation | Chuyển yêu cầu tự nhiên thành workflow DSL; validate, dry-run, duyệt, publish và kích hoạt theo lịch/sự kiện. |
| Governance | Quản lý quyền, workspace, approval, audit, checkpoint, retry, trace và ngân sách. |

Ví dụ: người dùng yêu cầu lập báo giá 20 laptop. Agent kiểm tra tồn kho, tra cứu khách hàng và giá, tạo báo giá nháp; chỉ gửi email test sau khi được người có quyền phê duyệt.

## 3. Kiến trúc định hướng

~~~mermaid
flowchart TD
    U[Web / Scheduler / Webhook] --> A[API / Auth / Workspace]
    A --> O[Agent Orchestrator]
    O --> R[RAG / Memory]
    O --> W[Workflow Designer / Validator / Runner]
    O --> S[Domain Agents / Skills]
    W --> S
    S --> P[Policy / Approval / Budget]
    P --> M[MCP Tool Gateway]
    M --> I[Integration Adapters]
    I --> E[Mock ERP / ERPNext / Email / CRM]
    E --> V[Verification / State / Result]
    R --> V
    O -.-> T[Logs / Traces / Metrics / Audit]
    W -.-> T
    P -.-> T
    M -.-> T
~~~

**Agent = Model + Harness.** Model hỗ trợ nhận dạng ý định, lập kế hoạch, sinh nội dung và workflow nháp. Harness thực thi các ràng buộc, quản lý context/state, điều phối công cụ, kiểm tra quyền, phê duyệt, kiểm chứng, phục hồi và quan sát hệ thống. Workflow đã publish được thực thi bằng engine tất định.

### Technology Stack V1 (đã chốt thiết kế, chưa cài đặt hoặc pin phiên bản)

| Thành phần | Định hướng |
| --- | --- |
| Frontend | React, TypeScript, Vite, Tailwind CSS, shadcn/ui |
| Backend | Python, FastAPI, Pydantic, SQLAlchemy, Alembic |
| Agent / workflow | LangGraph Supervisor + deterministic DSL/DAG engine |
| State, memory, RAG | PostgreSQL, pgvector |
| Worker / scheduler | Celery, Redis broker, Beat + PostgreSQL trigger registry |
| Integration | MCP SDK, REST adapters, Mock ERP trước, ERPNext sandbox sau, Mailpit |
| Observability | OpenTelemetry, Jaeger, structured JSON logs, Prometheus, Grafana |
| CI/CD | GitHub Actions, GHCR, Jenkins |
| Infrastructure | Docker Compose trước, Kubernetes/Helm khi có nhu cầu |

Chọn phương án B: nền tảng AI độc lập, modular monolith kết hợp worker, ERPNext là connector bên ngoài (không fork ERP). Mock ERP cho P1, tích hợp ERPNext sandbox P2; P0 chỉ khảo sát khi được phép. Nhà cung cấp LLM, hosting và phiên bản cụ thể sẽ được chốt theo yêu cầu, chi phí và kết quả thử nghiệm. Xem chi tiết trong tài liệu stack và kiến trúc.

## 4. Phạm vi use case

| ID | Use case | Phase | Harness chính |
| --- | --- | --- | --- |
| UC-01 | Orchestrator đa miền | P1 | K1 K5 K6 |
| UC-02 | Hỏi đáp SOP có citation | P1 | K3 |
| UC-03 | HR — nghỉ phép và chấm công | P3 | K2 K5 |
| UC-04 | Kế toán — OCR, đối chiếu và đề xuất | P3 | K1 K5 K8 |
| UC-05 | Sales/CRM — kiểm kho và báo giá qua MCP | P1 | K2 K6 K7 |
| UC-06 | Báo cáo định kỳ nhiều nguồn | P1 | K4 K5 K7 |
| UC-07 | Bộ nhớ dài hạn và context compaction | P1 | K4 K8 |
| UC-08 | Đề xuất skill/template từ mẫu lặp | P3 | K2 K7 K8 |
| UC-09 | RBAC/ABAC, tenant isolation và audit | P1 | K6 K8 |
| UC-10 | Marketing — lịch nội dung theo brand | P3 | K1 K3 K7 |
| UC-11 | CSKH — email và ticket nhiều lượt | P1 | K3 K4 |
| UC-12 | Text-to-Workflow — thiết kế DSL | P2 | K1 K2 K5 |
| UC-13 | Validation, dry-run, approval và publish | P2 | K5 K7 K8 |
| UC-14 | Event-triggered và scheduled automation | P2 | K2 K4 K5 |
| UC-15 | Checkpoint, recovery, retry và idempotency | P1 | K4 K5 K7 |
| UC-16 | Workspace và connector onboarding | P2 | K2 K6 K8 |
| UC-17 | Observability, Cost Management và Run Governance | P1 | K4 K7 K8 |

### Độ phủ harness

- **K1:** Model gateway, structured output, bounded agent loop.
- **K2:** Typed tools, skill registry và adapter.
- **K3:** RAG, ACL, citation và data provenance.
- **K4:** Session state, memory, compaction và checkpoint.
- **K5:** Workflow, scheduler và human-in-the-loop (HITL).
- **K6:** Multi-agent coordination và MCP.
- **K7:** Verification, evaluation và recovery.
- **K8:** Security, observability và cost governance.

P1 được thiết kế để phủ đủ K1–K8 với 9 use case. Các chức năng, độ phủ và tiêu chí trên là mục tiêu thiết kế, chưa phải kết quả thực nghiệm.

## 5. Cấu trúc dự án

~~~text
AI-Business-Automation-Platform/
├── frontend/                       # Giao diện người dùng
├── backend/
│   ├── agents/                     # Orchestrator, domain agents, model gateway
│   ├── workflows/                  # DSL, validation, runner, scheduling
│   ├── memory/                     # Session state, memory, checkpoint
│   ├── approvals/                  # Phê duyệt và HITL
│   └── api/                        # API, auth và workspace entrypoint
├── integrations/
│   ├── mock_erp/                   # ERP giả lập cho MVP và test
│   ├── erpnext/                    # Adapter ERPNext sandbox
│   ├── email/                      # Email connector
│   └── crm/                        # CRM connector
├── mcp-servers/                    # MCP servers và tool contracts
├── evals/                          # Gold datasets, runners, reports
├── tests/                          # Unit, contract, integration, security, E2E
├── policies/                       # Policy, RBAC/ABAC, risk và safety
├── skills/                         # Reusable skill/template contracts
├── infrastructure/
│   ├── docker/                     # Docker build/config
│   └── kubernetes/                 # Kubernetes manifests (giai đoạn sau)
├── docs/
│   └── design/                     # Đặc tả gốc, stack, kiến trúc và design patterns
├── docker-compose.yml              # Placeholder, chưa cấu hình dịch vụ
├── AGENTS.md                       # Quy tắc làm việc trong repository
└── README.md
~~~

Đây là cấu trúc khởi tạo đã giản lược theo yêu cầu của chủ dự án. Các thư mục như retrieval, observability, test suites và data fixtures sẽ được bổ sung khi bắt đầu triển khai nếu cần.

## 6. Tài liệu thiết kế

| Tài liệu | Mục đích |
| --- | --- |
| [AI_Business_Automation_Platform_Specification.md](docs/design/AI_Business_Automation_Platform_Specification.md) | Định hướng sản phẩm, phạm vi, kiến trúc, use case và roadmap tổng thể. |
| [AI_Business_Automation_Platform_Detailed_Requirements_v1.md](docs/design/AI_Business_Automation_Platform_Detailed_Requirements_v1.md) | Hợp đồng kỹ thuật, độ phủ harness, tiêu chí nghiệm thu, observability và evaluation. |
| [TECHNOLOGY_STACK.md](docs/design/TECHNOLOGY_STACK.md) | Stack V1, lý do chọn, giới hạn và công nghệ hoãn. |
| [SYSTEM_ARCHITECTURE.md](docs/design/SYSTEM_ARCHITECTURE.md) | Module, runtime, dữ liệu, bảo mật, telemetry và CI/CD. |
| [DESIGN_PATTERNS.md](docs/design/DESIGN_PATTERNS.md) | Mẫu pattern, chuẩn code sạch, nghiệp vụ và checklist review. |

Khi có khác biệt về tiêu chí, phase hoặc yêu cầu nghiệm thu, ưu tiên tài liệu yêu cầu chi tiết và xác nhận với chủ dự án trước khi thay đổi quyết định thiết kế.

## 7. Nguyên tắc an toàn và kiểm thử

- Chỉ dùng dữ liệu giả lập, mock connector hoặc sandbox ở các giai đoạn ban đầu.
- Mọi tool nghiệp vụ có typed schema, scope quyền, timeout, audit và kiểm chứng post-condition; không thực thi shell/SQL/script tùy ý từ LLM.
- Action rủi ro phải qua policy và approval hợp lệ; retry/replay không được tạo tác động trùng.
- Không ghi raw prompt, PII, secret hoặc payload nghiệp vụ nhạy cảm vào telemetry.
- Log có cấu trúc; trace có root span, span theo operation, correlation ID, run ID và quan hệ parent/link; audit tách khỏi debug log. Theo dõi chi phí/token, trạng thái và latency; usage chưa biết phải ghi unknown.
- Tách gold eval khỏi runtime. Kiểm thử theo từng UC gồm chức năng (F), harness (H) và kiểm chứng (E); chỉ PASS khi đủ cả ba.
- Các gate bảo mật gồm 0 truy cập trái phép/rò rỉ, 0 tác động trùng ngoài expected và đầy đủ bằng chứng trace/audit trên bộ test khóa. Xem ngưỡng cụ thể trong đặc tả chi tiết.
- Không công bố kết quả, tính production-ready hoặc SLA nếu chưa có bằng chứng đo lường và nghiệm thu.

## 8. Roadmap

| Phase | Phạm vi dự kiến |
| --- | --- |
| P0 — Foundation | Chốt contract, schema, dữ liệu, threat model, MCP và thiết kế trace/audit. |
| P1 — MVP | Orchestrator, RAG, Sales/CRM, reports, memory, RBAC, CSKH, recovery và observability cơ bản; Mock ERP qua MCP. |
| P2 — Automation | Workflow builder, dry-run, approval/publish, trigger, connector onboarding và ERPNext sandbox. |
| P3 — Production-like | HR, accounting, marketing, skill templates; CI/CD, fault/load/restore tests và hạ tầng theo nhu cầu. |
| P4 — Product | Tùy chỉnh theo ngành, onboarding lặp lại, UX test và mở rộng connector. |

## 9. Khởi chạy

Chưa có ứng dụng AI, dependencies ứng dụng, migrations hoặc application Docker Compose khả dụng. Không chạy root Docker Compose tại thời điểm này. Đã chuẩn bị CI/CD training fixture độc lập với GitHub Actions, GHCR, Jenkins local, PR/issue templates để học P0; đây không phải triển khai hoặc nghiệm thu UC. Xem [CI_CD_LAB.md](docs/guide/CI_CD_LAB.md) để thực hành thủ công (Jenkins agent Docker socket có cảnh báo và profile opt-in). Hướng dẫn setup ứng dụng, seed/reset, tests/deployment sẽ được bổ sung theo từng phase.

## 10. Quy trình phát triển

1. Đọc đặc tả sản phẩm, yêu cầu chi tiết và AGENTS.md.
2. Chọn UC/phase, chốt contract, ràng buộc và acceptance criteria.
3. Thiết kế fixture và test, triển khai harness và chức năng.
4. Chạy unit/contract/integration/eval/security phù hợp; ghi kết quả cùng trace và audit evidence.
5. Cập nhật tài liệu, giới hạn và quyết định release dựa trên kết quả thật.
