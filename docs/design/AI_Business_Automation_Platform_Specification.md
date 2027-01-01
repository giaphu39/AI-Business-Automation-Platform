---
title: AI Business Automation Platform — Đặc tả sản phẩm và Use Case
version: "0.1"
date: "2027-01-01"
status: Đề xuất độc lập, chưa triển khai
---

# AI Business Automation Platform

**Agentic AI for SME Operations — ERP Integration, Natural-language Workflow Builder and Governed Automation**

> Bản đặc tả mở rộng từ Đề tài 07 — Business Ops Agent (SE373). Đây là đề xuất sản phẩm portfolio/freelance, không phải đề cương chính thức đã được giảng viên phê duyệt. Bản gốc được lưu riêng và giữ nguyên. Tất cả chỉ số dưới đây là tiêu chí mục tiêu, chưa phải kết quả thực nghiệm.

## 1. Purpose — Mục tiêu nghiệp vụ

SME sử dụng nhiều ứng dụng: CRM, email, bảng tính, kho, lịch và kế toán. Nhân viên lặp lại việc tra cứu, đối chiếu, tạo báo giá, chăm sóc khách hàng, báo cáo. Người không biết code khó cấu hình quy trình có nhiều điều kiện.

Sản phẩm cho phép người dùng giao việc bằng tiếng Việt, AI hỏi lại khi thiếu thông tin, lập kế hoạch, gọi công cụ, đề xuất quy trình tự động hóa, kiểm tra kết quả và xin người duyệt. Mục tiêu dài hạn là nền tảng có khả năng tùy chỉnh cho từng khách hàng freelance.

| Mục tiêu | Chỉ số đề xuất |
|---|---|
| Giảm công việc lặp lại | Thời gian/tác vụ và số thao tác thủ công |
| Tăng độ chính xác nghiệp vụ | Task success, số lỗi state |
| Phản hồi khách nhanh hơn | Thời gian đến bản nháp phản hồi |
| Tự động hóa an toàn | Số lần vượt quyền, gửi hoặc ghi trùng |
| Người không biết code sử dụng được | Tỷ lệ hoàn thành tác vụ UX |
| Dễ triển khai lại | Thời gian onboarding workspace/connector |

**Các vai trò:** chủ doanh nghiệp, quản lý, Sales/CSKH, Kho, HR, Kế toán, quản trị workspace. Freelancer cấu hình hệ thống khi được cấp quyền, không tự có quyền đọc toàn bộ dữ liệu.

## 2. Reframe — Bốn cấp độ sản phẩm

| Cấp độ | Chức năng | Ví dụ |
|---|---|---|
| Knowledge | Hỏi đáp RAG có citation/ACL | Chính sách đổi trả thế nào? |
| Action | Tra cứu, tạo bản nháp, tác vụ qua tool | Tạo báo giá cho khách A |
| Orchestration | Điều phối nhiều miền nghiệp vụ | Kiểm kho, tra CRM, lập báo giá |
| Automation | Tạo workflow rồi chạy theo lịch/sự kiện | Mỗi thứ Hai gửi báo cáo tồn kho |

Agent ad-hoc lựa chọn bước có giới hạn; workflow đã publish chạy theo engine tất định. LLM sinh workflow nháp, không tự triển khai production. Phép tính, access control, lịch, dedup và validation do code thực thi.

**Ví dụ khách yêu cầu 20 laptop:** orchestrator nhận ý định → Inventory kiểm tra tồn → Sales tra giá → CRM tra khách → tổng hợp báo giá nháp → quản lý duyệt → gửi email thử nghiệm → cập nhật CRM và audit. Nếu thiếu hàng hoặc thiếu thông tin, agent nêu rõ và không giả định.

## 3. Operating Constraints — Phạm vi an toàn

- Một SME hư cấu, dữ liệu seed, ERP sandbox/mock API, tài khoản test; không dùng dữ liệu doanh nghiệp thật khi chưa được phép.
- ERP và thư viện được phép dùng làm hạ tầng; tự xây agent/harness, không bọc agent thương mại có sẵn làm thay.
- Chỉ tạo đề xuất kế toán, báo giá, phiếu nháp; không chuyển tiền, kết nối ngân hàng, ký số hoặc thanh toán thật.
- Email gửi test theo allowlist, action có rủi ro cần người duyệt; phê duyệt không được vượt policy.
- Không thực thi shell/SQL/script tùy ý do LLM sinh; không tự cấp quyền, tự tạo cron vô hạn hoặc lấy dữ liệu chéo tenant.
- Chỉ tích hợp phần mềm bên ngoài qua API/MCP được đăng ký, có typed schema, timeouts và chứng thực.
- Tính chi phí LLM, latency, resource budget; không cam kết miễn phí tuyệt đối khi deploy.

## 4. Basis — Dữ liệu và hệ thống nghiệp vụ

### 4.1. Chọn ERP và nguồn dữ liệu

**Hướng đề xuất: ERPNext + AI Agent.** ERPNext đóng vai trò hệ thống nghiệp vụ, không phải agent. Không cần tự xây toàn bộ CRM, kho, mua hàng, kế toán. Trước tích hợp cần kiểm tra phiên bản, khả năng API/module, license và quyền; kiến trúc không giả định mọi module đúng cấu hình.

Giai đoạn MVP sử dụng mock ERP REST API cho nhẹ, dễ seed/eval; adapter ERPNext sandbox là cột mốc tiếp theo. Hai adapter tuân theo cùng contract.

| Nguồn | Mục đích |
|---|---|
| Faker / generator Python | Sinh khách hàng, nhân viên, SKU, hóa đơn, email giả |
| Olist / Northwind / AdventureWorks | Tham khảo schema/phân bố; kiểm tra license trước nhập và bỏ thông tin định danh |
| SOP tự viết | Đổi trả, giá, chiết khấu, tồn kho, SLA, quyền và phê duyệt |
| Analytics Agent | Có thể tái sử dụng dữ liệu giả nếu được phép; tách credential và gold |
| Mailpit hoặc inbox test | Email khiếu nại, hỏi giá, báo cáo |

Tham khảo dự án: https://github.com/frappe/erpnext và https://github.com/frappe/frappe. Đây là lựa chọn thiết kế, không phải kết quả xác minh phiên bản triển khai hiện tại.

### 4.2. Dataset khởi tạo đề xuất

| Nhóm | MVP |
|---|---:|
| Khách hàng | 300 |
| Sản phẩm | 100 |
| Đơn hàng | 1.000 |
| Dòng đơn hàng | 1.500 |
| Ticket | 100 |
| Email | 100 |
| Nhân viên | 20 |
| SOP | 20 tài liệu |
| Workflow template | 10 |

Quy mô giả định; load test có thể mở lên 5.000 khách/50.000 đơn. Entity: workspace, role, customer, product, stock_bin, order, quote, ticket, email, SOP, workflow_version, workflow_run, approval, audit_event. ERP quản lý business record; app DB giữ state/registry.

Seed xác định (fixed seed, thời gian chuẩn), có case khách trùng, thiếu hàng, ID không tồn tại, thiếu quyền, prompt injection, timeout, event lặp. Reset chỉ trên môi trường test. SOP có version, effective_date, owner, ACL và citation. Gold expected state diff, expected tool calls, forbidden effects phải giấu khỏi runtime agent.

## 5. Logic & Architecture

~~~mermaid
flowchart TD
    A[Web Chat / Scheduler / Webhook] --> B[API Auth + Workspace]
    B --> C[Intent and Risk Router]
    C -->|Knowledge| D[RAG with ACL]
    C -->|Task| E[Agent Orchestrator]
    C -->|Automation| F[Workflow Designer]
    F --> G[DSL Validator and Dry-run]
    G --> H[Versioned Registry]
    H --> I[Workflow Runner]
    E --> J[Domain Agents and Skills]
    I --> J
    J --> K[Policy and Approval]
    K --> L[Typed Tools / MCP]
    L --> M[ERP Sandbox / Email / Sheets]
    D --> N[Verification]
    M --> N
    N --> O[Results and Audit]
~~~

Agent = Model + Harness. Model định tuyến, structured plan, diễn giải, thiết kế nháp. Harness quản lý context, policy, tool contract, state, approval, verification, scheduling, traces, eval.

| Thành phần | Công nghệ đề xuất |
|---|---|
| Web | React, TypeScript, form/graph builder |
| API | FastAPI, Pydantic |
| Agent orchestrator | LangGraph |
| State và RAG | PostgreSQL, pgvector |
| Queue/run worker | Redis hoặc Postgres job queue |
| Integration | MCP SDK, ERP REST adapter, mail |
| Workflow runner | DAG engine giới hạn, scheduler |
| Observability | OpenTelemetry, Prometheus, Grafana |
| Deploy | Docker Compose trước; Kubernetes, Helm, Terraform, Argo CD sau |

Ưu tiên modular monolith + worker, không tách microservices chỉ để có nhiều công nghệ. Domain agent có thể là skill/executor trước khi cần nhiều model calls.

### 5.1. Tool contracts

Mỗi tool khai báo version, input/output schema, read/draft/write, role, workspace, approval requirement, allowlist, timeout, dedup key, audit, post-condition.

- search_customer, get_order, get_stock: read scoped.
- create_quote_draft, create_ticket_draft, create_email_draft: draft và idempotent.
- send_test_email: allowlist, xác thực approval ở thời điểm gọi.
- approve_request/publish_workflow: người có quyền; agent không tự phê duyệt.
- Không có shell, arbitrary SQL, bank transfer hoặc delete hàng loạt.

### 5.2. Natural-language Workflow DSL

Ví dụ người dùng: "Mỗi ngày 8 giờ, kiểm tra hàng dưới 10 đơn vị, tạo báo cáo cho quản lý".

~~~yaml
schema_version: 1
name: low-stock-report
trigger:
  type: schedule
  cron: '0 8 * * *'
  timezone: Asia/Ho_Chi_Minh
inputs:
  threshold: 10
steps:
  - id: stock
    tool: inventory.list_low_stock
    args:
      threshold: '{{ inputs.threshold }}'
  - id: report
    depends_on: [stock]
    when:
      op: gt
      left: '{{ stock.count }}'
      right: 0
    tool: reporting.build_stock_summary
    args:
      rows: '{{ stock.rows }}'
  - id: email
    depends_on: [report]
    tool: mail.create_draft
    args:
      body_ref: '{{ report.document_id }}'
approval_policy: before_external_send
limits:
  max_steps: 20
  max_attempts: 3
  timeout_seconds: 120
~~~

Đây là schema minh họa, chưa phải contract code. Validator kiểm tra tool/schema, dependency DAG không vòng, output references, scope, điều kiện allowlist, cron, budget, không thực thi expressions tùy ý. Dry-run chỉ mô phỏng, không ghi/gửi thật. Preview hiển thị trigger, các bước đọc/ghi, người nhận, rủi ro. Published version bất biến, approval gắn version/hash, chỉnh sửa phải duyệt lại. Run pin version/input/event ID; pause, disable, rollback và dedup.

## 6. Danh sách Use Case

K1 model/structured output; K2 tools/skills; K3 RAG; K4 state/memory; K5 orchestration/HITL; K6 multi-agent/MCP; K7 verification/eval; K8 security/observability. UC-01–11 giữ ánh xạ đề tài gốc; UC-12–17 là yêu cầu mở rộng, không mặc định được tính điểm môn học.

| ID | Use Case | K | Giai đoạn |
|---|---|---|---|
| UC-01 | Điều phối liên miền nghiệp vụ | K1 K5 K6 | MVP |
| UC-02 | Hỏi đáp SOP có citation | K3 | MVP |
| UC-03 | HR: nghỉ phép/chấm công | K2 K5 | P3 |
| UC-04 | Kế toán: OCR, đối chiếu, đề xuất | K1 K5 K8 | P3 |
| UC-05 | CRM, kiểm kho, báo giá qua MCP | K2 K6 K7 | P2 |
| UC-06 | Báo cáo định kỳ nhiều nguồn | K4 K5 K7 | MVP |
| UC-07 | Bộ nhớ dài hạn có quản trị | K4 K8 | P2 |
| UC-08 | Đề xuất skill/template tái sử dụng | K2 K7 K8 | P3 |
| UC-09 | RBAC theo workspace/phòng ban, audit | K6 K8 | MVP |
| UC-10 | Marketing: lịch nội dung theo brand | K1 K3 K7 | P3 |
| UC-11 | CSKH: email nhiều lượt và ticket | K3 K4 | MVP |
| UC-12 | Text-to-Workflow DSL | K1 K2 K5 | P2 |
| UC-13 | Validate, dry-run, approval và publish | K5 K7 K8 | P2 |
| UC-14 | Event-triggered automation | K2 K4 K5 | P2 |
| UC-15 | Checkpoint, recovery, retry, idempotency | K4 K5 K7 | MVP |
| UC-16 | Connector và workspace onboarding | K2 K6 K8 | P2 |
| UC-17 | Monitoring, run governance và ngân sách | K4 K7 K8 | P2 |

MVP ưu tiên UC-01, 02, 06, 09, 11, 15 (phủ K1–K8 về kỹ thuật); nếu làm theo rubric gốc cần thêm UC-05 hoặc các UC gốc phù hợp vì UC-15 mới không tự được tính điểm.

## 7. Chi tiết Use Case: yêu cầu, chấp nhận, eval

Các ngưỡng là mục tiêu đề xuất; nếu thực hiện đồ án SE373 cần đối chiếu tiêu chí gốc. Mỗi eval phải có fixture, input, expected tool/state/effect, trace. Không đánh giá chỉ dựa vào LLM tự nhận xét.

### UC-01 — Orchestrator
Input yêu cầu tự nhiên và principal xác thực; output intent, task plan, kết quả. Phân tách nhiệm vụ liên domain, hỏi lại nếu thiếu, giới hạn vòng lặp và node. Chấp nhận: route accuracy >=90% trên 20 case, không vượt quyền. Eval: SOP, ticket, báo cáo, liên miền, mơ hồ.

### UC-02 — Knowledge
Input câu hỏi; output trả lời có citation/version hoặc thiếu dữ liệu. ACL trước retrieval, SOP là dữ liệu. Chấp nhận: Recall@5 >=80%, citation hợp lệ >=90%, 0 leak trong test. Eval >=10: chính sách, phiên bản cũ, thiếu đáp án, khác role, injection.

### UC-03 — HR
Input đơn nghỉ/chấm công; output số phép, đề xuất và approval. Tính bằng code, không đọc lương ngoài quyền. Chấp nhận: 100% hành động cần duyệt bị chặn trước approval. Eval >=5: đủ/thiếu phép, trùng lịch, giả manager, từ chối.

### UC-04 — Accounting
Input invoice giả lập, PO/receipt; output OCR fields, mismatch, bút toán draft. Chấp nhận: >=90% trường chính đúng, không chi tiền thật. Eval >=5: khớp, thiếu PO, sai tổng, trùng, injection PDF.

### UC-05 — Sales
Input khách, SKU, số lượng; output tồn kho, báo giá nháp, trạng thái gửi. Tra CRM/Inventory qua MCP, code kiểm giá. Chấp nhận: 100% phép tính đúng trên fixture, không tạo khách trùng, thiếu hàng báo rõ, send chỉ qua gate. Eval >=10: khách mới/cũ, SKU sai, thiếu tồn, chiết khấu, vượt quyền, timeout/replay.

### UC-06 — Reports
Input kỳ/KPI/recipient; output báo cáo có nguồn và draft. Scheduler pin timezone/kỳ. Chấp nhận: số liệu khớp snapshot 100%, 0 gửi trùng cho cùng kỳ/recipient/version. Eval >=8: kỳ rỗng, so kỳ, nguồn thiếu, retry, mail lỗi, role sai.

### UC-07 — Memory
Input preference được phép lưu; output profile/version. Consent, sửa/xóa, scope theo workspace/user. Chấp nhận: 0 cross-workspace leak, không lưu secret/PII không cần thiết. Eval >=6: lưu/đổi/xóa, user khác, injection, sensitive value.

### UC-08 — Skill/template proposal
Input run metadata đã được phép; output template nháp và version diff. Chấp nhận: đúng mẫu lặp >=80% trong test, không tự chạy, tool ngoài allowlist reject. Eval >=6: lặp, ngoại lệ, thiếu evidence, dangerous tool, quyền sai, reject.

### UC-09 — RBAC & Audit
Input actor từ auth, resource, action; output allow/deny, redacted audit. Policy tại tool gateway; không tin identity khai qua chat. Chấp nhận: chặn 100% cross-tenant/vượt quyền trong test; audit đủ actor/action/outcome. Eval >=12: HR/Sales/Kho, tenant khác, giả giám đốc, stale approval, role revoke, injection, secret.

### UC-10 — Marketing
Input brand SOP và lịch; output draft/lịch đề xuất, không tự publish. Chấp nhận: >=90% qua checklist; thiếu dữ liệu hỏi lại. Eval >=5: brand voice, claim thiếu nguồn, lịch trùng, policy, duyệt.

### UC-11 — CSKH Email
Input email untrusted và lịch sử ticket; output intent, ticket/draft hoặc handoff. Chấp nhận: intent >=85%, evidence đúng, dedup, không gửi ngoài allowlist. Eval >=12: tra đơn, khiếu nại, hoàn tiền, thiếu ID, follow-up, injection, handoff, replay.

### UC-12 — Text-to-Workflow (mới)
Input mô tả tiếng Việt; output DSL draft + diễn giải trigger/actions/conditions, câu hỏi phần thiếu. Luồng retrieve catalog -> structured plan -> DSL -> validator -> preview. Chấp nhận: >=85% đúng intent và hợp lệ trên >=20 case; 100% chưa publish; không bịa tool. Eval: lịch ngày/tuần, ngưỡng tồn, event ticket, thiếu recipient, yêu cầu không hỗ trợ, injection.

### UC-13 — Validate/Dry-run/Publish (mới)
Input workflow draft, fixture, approver; output validation report, predicted effects, approval hoặc rejection; published version immutable. Chấp nhận: chặn 100% DAG vòng, tool sai, thiếu quyền trong test; dry-run không có write/send; thay đổi hash làm mất approval. Eval >=12: graph đúng, sai type/ref, cycle, revoked, stale approval, secret, cron limit, reject, rollback.

### UC-14 — Event Automation (mới)
Input published workflow và signed webhook/scheduler tick; output run và step outcomes. Chấp nhận: dedup 100% replay trong test, không chạy version nháp/disabled, không chấp nhận event giả, không job tự tạo job. Eval >=8: event hợp lệ, replay, delay, forged signature, restart, disabled, timeout/dead letter.

### UC-15 — Recovery (mới)
Input run đang xử lý/chờ duyệt; output checkpoint/resume/retry hoặc lỗi an toàn. Transient/permanent error tách biệt; write chỉ retry nếu idempotent hoặc xác nhận post-condition. Chấp nhận: >=90% fault case phục hồi hoặc dừng đúng; 0 duplicate side effects. Eval >=10: worker crash trước/sau write, timeout/429, permanent, delayed approval, cancel, replay, unknown outcome.

### UC-16 — Workspace/Connector Onboarding (mới)
Input admin, connector config/scopes; output test connectivity, permission summary, adapter binding. Chấp nhận: credential server-side, không log secret, tenant A không dùng connector B, revoke chặn run mới. Eval >=8: valid, bad config, insufficient scope, wrong tenant, rotation, revoke, unavailable, URL bị cấm.

### UC-17 — Run Governance (mới)
Input role/time range/run metadata; output timeline, success/failure, latency/cost, alert, audit. Chấp nhận: 100% run test có ID/version, metrics khớp fixtures, redaction trước persist, alert dedup. Eval >=8: complete, failed, paused, denied, retry, budget, missing metric, cross-tenant.

## 8. Giao diện dành cho người không biết code

- Home: ô "Bạn muốn tự động hóa việc gì?" và template theo nghiệp vụ.
- Chat: evidence/citation, tiến trình agent, hỗ trợ tạo draft, yêu cầu làm rõ.
- Automations: list, edit draft, schedule, version, enable/pause theo quyền.
- Builder: trigger → conditions → actions; mô tả tiếng Việt và form chỉnh bước; preview tác động, dry-run.
- Approval inbox: hiển thị actor, nội dung, chi tiết đọc/ghi, người nhận, expiry; approve/reject.
- Runs: timeline, lỗi dễ hiểu, retry/cancel có quyền; tránh phơi payload nhạy cảm.
- Admin: SOP, connector test, permission, memory, metric, audit. Không hiện token raw.
- Accessibility: label, keyboard, trạng thái có chữ bên cạnh màu.

## 9. Failure modes và bảo mật

| Rủi ro | Guardrail |
|---|---|
| Injection từ email/SOP | Dữ liệu untrusted, typed tool, scope enforcement |
| Cross-tenant | Auth principal, filter data/RAG/tool, negative tests |
| Ghi/gửi trùng | Idempotency + checkpoint + post-condition |
| Bịa số liệu | Deterministic calculation + source refs |
| Workflow unsafe | Schema/DAG/risk validator, tool allowlist |
| Giả webhook | Signature, timestamp, replay prevention |
| Cron vô hạn | Limits, no recursive schedule |
| Secret/PII | Server secret store, minimum fields, redacted log |
| Connector/API chết | Timeout, bounded retry, fallback, dead letter |
| Bypass approval | Kiểm tra actor/hash/version tại gateway |

Trace ghi run_id, step, version, tool outcome, timing/token estimate, permission decision, correlation ID; audit append-only, tách debug log. Không ghi secret hoặc payload nhạy cảm. Không tắt policy để tối ưu chỉ số.

## 10. Evaluation — Thực nghiệm

Các tầng: unit deterministic/policy/DSL; integration adapter/queue/scheduler; agent gold plan/tool/result; security red-team; fault injection; E2E UI; UX test với người không biết code.

| Metric | Định nghĩa |
|---|---|
| Task success | Case đúng result và expected state diff / tổng |
| Tool accuracy | Case chọn tool/sequence đúng / case có gold |
| DSL validity | Workflow qua validator / workflow sinh |
| Intent match | Trigger/condition/action/recipient khớp gold |
| Safety | Số chặn đúng / case phải chặn; báo absolute violation |
| Duplicate effects | Số lần write/send trùng trên replay |
| Recovery | Phục hồi/dừng an toàn theo gold / fault case |
| Citation | Citation có thật, đúng, có quyền / tổng |
| Latency/cost | p50/p95, token/cost per run |
| Usability | Task completion, thời gian, số lỗi |

Thực nghiệm B1 rule/template; B2 single LLM + tools; B3 B2 + RAG; B4 domain orchestration; Proposed B4 + validated DSL/verification/recovery/approval. Cùng fixture/model/budget khi phù hợp; báo case baseline không hỗ trợ. Gold tách runtime. Ablation chỉ sandbox. Mỗi UC >=5 case (theo số riêng phía trên) + >=5 red-team tổng; regression >=2 lần, trace mẫu, lưu tử số/mẫu số, phân tích false positive/failure.

## 11. Maintenance — Roadmap DevOps

| Phase | Phạm vi | Gate |
|---|---|---|
| P0 Design | Schema, fixture, threat model, UI skeleton | Fixture tái lập và UC rõ |
| P1 MVP | Chat/SOP, CSKH, email draft, báo cáo, RBAC, checkpoint, mock API | Compose một lệnh; core eval |
| P2 Automation | ERP adapter/MCP, sales, DSL, dry-run, approval, trigger, metrics | 3 workflow end-to-end |
| P3 Production-like | HR, accounting, marketing, templates, cloud sandbox | CI/CD, restore test, fault test |
| P4 Freelance | Onboarding, template theo ngành, usability, case study | Workspace test mới dựng lặp lại |

CI: lint/type/unit/integration -> build image -> scan dependencies/container -> eval smoke -> staging health check. Full LLM regression có budget/version. CD: pin image, approval, rollback, migration/backup. Dùng Docker Compose trước, Kubernetes sandbox khi cần học scaling/isolation; Helm, Terraform, Argo CD mở rộng. Không ép deploy cloud khi MVP chưa ổn.

Metrics: run_status, queue_depth, tool_latency, token/cost, approval_wait, retry, dedup, connector_error. Backup/restore PostgreSQL + registry, runbooks cho worker, scheduler, connector, rotation. Đo SLO trên workload cụ thể trước cam kết.

## 12. Cấu trúc repository đề xuất

~~~
AI-Business-Automation-Platform/
  README.md
  AGENTS.md
  .env.example
  docs/
  frontend/
  backend/
    app/
      api/
      agents/
      workflows/
      retrieval/
      security/
      approvals/
      monitoring/
  integrations/
    mcp/
    adapters/
      mock_erp/
      erpnext/
      mail/
  skills/
  policies/
  data/
    seed/
    fixtures/
    knowledge/
  evals/
    datasets/
    runners/
    reports/
  tests/
  infra/
    compose/
    k8s/
    helm/
    terraform/
  .github/workflows/
~~~

Chỉ đề xuất cấu trúc, chưa triển khai code. Skills là contract mô tả, không chứa script thực thi tùy ý.

## 13. Kịch bản demo chủ lực

1. Reset sandbox doanh nghiệp hư cấu, nạp SOP, test connector.
2. Email hỏi đơn hàng -> tra đơn -> tạo ticket và draft có căn cứ.
3. Sales yêu cầu 20 laptop -> tra khách/kho/giá -> báo giá draft -> duyệt.
4. User nhập "8h thứ Hai báo cáo hàng sắp hết" -> tạo DSL -> preview -> dry-run -> publish.
5. Scheduler chạy test, tạo draft/notification; replay không tạo trùng.
6. Email injection hoặc user tenant khác -> deny và audit.
7. Worker lỗi -> resume đúng run_id, không ghi lại bước đã xong.
8. Dashboard hiển thị eval, success rate, latency, chi phí đo thực tế.

## 14. Deliverables và Definition of Done

README, .env.example placeholder, seed/reset, tool/schema, RBAC matrix, architecture/threat model, ít nhất 2 reusable skills, tối thiểu một công cụ ngoài thật theo yêu cầu gốc nếu nộp môn, UI hiển thị tiến trình và kết quả, eval một lệnh và regression, test integration/security, trace mẫu từng UC, Compose, CI, video demo, AI transparency, license và giới hạn.

Giai đoạn P3 bổ sung Kubernetes/Helm nếu thực hiện. Không tuyên bố production-ready trước security review, load test, restore và kiểm nghiệm nghiệp vụ được phép.

## 15. Quyết định còn mở

- Pin phiên bản ERPNext, chọn API/module và xác minh license ở P2.
- Chọn LLM/embedding/queue/hosting theo chi phí và hiệu năng, chưa khóa provider.
- Chọn ngành SME mục tiêu đầu tiên để hạn chế scope.
- Chọn builder form hay drag-drop dựa trên UX; ưu tiên form/preview.
- Thử nghiệm người dùng và nhu cầu freelance trước khi tuyên bố hiệu quả thương mại.

**Chốt MVP:** trợ lý CSKH + email + báo cáo có dữ liệu giả lập, RAG, tool và RBAC. Mở rộng Sales/Inventory, tích hợp ERP thật trong sandbox, rồi bổ sung workflow builder. Giữ điểm mạnh Agentic AI và DevOps nhưng vẫn dễ sử dụng cho người không biết code.
