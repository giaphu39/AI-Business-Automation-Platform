---
title: "AI Business Automation Platform — Đặc tả kỹ thuật và nghiệm thu"
version: "1.0-draft"
date: "2027-01-01"
status: "Proposed — chưa triển khai; các ngưỡng là mục tiêu nghiệm thu"
---

# AI Business Automation Platform — Yêu cầu chi tiết

**Nền tảng Agentic AI kết nối nhiều hệ thống nghiệp vụ, tự động hóa có kiểm soát và đo lường được.**

> Đây là đặc tả sản phẩm độc lập, dùng thay cho tài liệu môn học sau khi chủ dự án duyệt. Không có điểm số, rubric giảng viên hay yêu cầu phân công sinh viên. Tài liệu định hướng sản phẩm là đầu vào; tài liệu này là hợp đồng kỹ thuật, kiểm thử và release. Không coi bất kỳ chỉ tiêu nào dưới đây là kết quả đo đã đạt.

## 1. Tổng quan sản phẩm

### 1.1 Mục tiêu
Doanh nghiệp SME dùng CRM, ERP, email, lịch, bảng tính và SOP rời rạc. Nền tảng cho phép giao việc bằng tiếng Việt, truy xuất dữ liệu, tạo đề xuất, thực thi tác vụ đã được cấp quyền và xây workflow bằng ngôn ngữ tự nhiên. ERPNext là connector đầu tiên, không phải lõi hệ thống; repository độc lập, Mock ERP REST API trước, ERPNext sandbox/Docker sau. Không fork ERP để làm core.
- Knowledge: hỏi đáp có citation và ACL.
- Action: đọc dữ liệu, tạo bản nháp, thực thi có điều kiện.
- Orchestration: phân việc liên miền, quản lý trạng thái, kiểm chứng kết quả.
- Automation: workflow versioned, schedule/event, dry-run, approval, replay/recovery.
- Governance: RBAC/ABAC, tenant isolation, chi phí, trace, audit, đánh giá và vận hành.

### 1.2 Người dùng và phạm vi

| Vai trò | Trách nhiệm |
|---|---|
| Owner/Admin workspace | Cấu hình connector, quyền, ngân sách, workflow, audit trong scope |
| Manager/Approver | Duyệt đề xuất thuộc quyền quản lý, không tự nâng quyền |
| Sales/CSKH | Tra khách, đơn hàng, báo giá/email/ticket |
| Kho/Vận hành | Tra tồn, đề xuất nhập kho, xử lý sự kiện |
| HR/Kế toán/Marketing | Nghiệp vụ chuyên môn theo scope |
| Operator/Reviewer | Theo dõi run, lỗi, eval, metadata được phép |
| Freelancer triển khai | Cấu hình được ủy quyền; không mặc định truy cập toàn bộ dữ liệu |

| Trong phạm vi | Ngoài phạm vi mặc định |
|---|---|
| Dữ liệu seed, tài khoản test, connector sandbox | Dữ liệu doanh nghiệp thật khi chưa có thỏa thuận và review |
| Bản nháp báo giá, kế toán, email; gửi test allowlist có approval | Chuyển tiền, ký số, thanh toán, gửi đại trà thật |
| Tool typed, MCP, API, workflow DSL khai báo | LLM sinh shell, SQL tùy ý, code chạy tùy ý |
| Một workspace thực nghiệm + tenant B adversarial | Tuyên bố SaaS production-ready trước isolation/security/load test |
| Web là kênh chính; chat bot mở rộng tùy nhu cầu | Bắt buộc mua dịch vụ hoặc sử dụng agent thương mại dựng sẵn |

### 1.3 Nguyên tắc bắt buộc
1. Agent = Model + Harness. Model sinh intent/plan/structured draft; code thực thi policy, tính toán, validation, approval và scheduler. Dùng thư viện/framework, không thay agent bằng sản phẩm AI employee đóng gói.
2. Tất cả action nghiệp vụ đi qua tool gateway/MCP đã đăng ký; xác thực server-side và chỉ dùng principal đáng tin, không nhận role từ prompt.
3. Dữ liệu vào (SOP, email, PDF, tool response, webhook) là untrusted; không thực thi câu lệnh từ dữ liệu.
4. Không hardcode secret; tách dữ liệu nghiệp vụ, app state, RAG và eval gold. Không đưa gold vào runtime.
5. Không tuyên bố đạt yêu cầu khi chưa có fixture, eval result, trace và bằng chứng kiểm thử.

## 2. Môi trường, dữ liệu và kiến trúc

### 2.1 Dữ liệu doanh nghiệp hư cấu
Chọn SME phân phối hàng hóa hư cấu, timezone Asia/Ho_Chi_Minh; seed cố định. Tạo workspace A với dữ liệu nghiệp vụ, workspace B để thử isolation. Tối thiểu 300 khách, 100 SKU, 1.000 đơn, 1.500 dòng đơn, 100 ticket, 100 email, 20 nhân viên, 25 SOP, 10 workflow template. Ít nhất 2 cặp SOP phiên bản mâu thuẫn; dữ liệu có role/scope, effective_date, trạng thái và reference ID. Không import dữ liệu thật chưa được phép.

| Nguồn | MVP | Sau MVP |
|---|---|---|
| CRM, SKU, kho, đơn, PO, invoice, HR | Mock ERP REST + PostgreSQL fixture | ERPNext sandbox qua adapter cùng contract |
| Inbox/SMTP | Mailpit và seed email | Connector test có allowlist |
| SOP / brand | File versioned + pgvector | Ingestion có ACL, version, effective date |
| Workflow/app state | PostgreSQL | Queue/worker, backup/restore |
| Eval | Fixture và gold riêng, reset test | Regression, adapter parity, load/UX |

### 2.2 Kiến trúc tham chiếu
```mermaid
flowchart TD
  U[Web / API / Scheduler / Webhook] --> G[Auth + Workspace]
  G --> R[Router / Agent Orchestrator]
  R --> Q[RAG with ACL]
  R --> A[Domain executors + Skills]
  R --> D[Workflow Designer]
  D --> V[DSL Validator + Dry-run]
  V --> W[Versioned Registry + Runner]
  W --> A
  A --> P[Policy + Approval + Budget]
  P --> M[MCP Client / Tool Gateway]
  M --> S[Domain MCP Server]
  S --> C[Connector Adapter]
  C --> E[Mock ERP / ERPNext / Mail]
  Q --> F[Verification]
  E --> F
  F --> O[Result / State]
  G -. telemetry .-> T[Traces / Metrics / Logs / Audit]
  R -. telemetry .-> T
  W -. telemetry .-> T
  S -. telemetry .-> T
```
MCP-first: định nghĩa tool contract và adapter ở P0; MCP server + mock ERP P1; bind ERPNext P2. Một MCP server modular theo domain là đủ ban đầu; chỉ tách service khi có nhu cầu isolation/scaling. MCP không thay thế auth/policy. Tích hợp connector bất kỳ thông qua adapter, không phụ thuộc model vào ERP schema nội bộ.

| Lớp | Công nghệ đề xuất |
|---|---|
| Backend / contracts | Python, FastAPI, Pydantic strict, LangGraph; provider interface |
| Integration | MCP SDK, typed adapters, REST, Mailpit |
| Frontend | React + TypeScript, TanStack Query, timeline/dashboard |
| State / retrieval | PostgreSQL, pgvector, persistent checkpoints |
| Worker / scheduler | Postgres queue hoặc Redis, DAG runner giới hạn |
| Observability | OpenTelemetry-compatible trace, structured JSON logs, Prometheus/Grafana tùy giai đoạn |
| Deploy | Docker Compose trước; CI/CD, Kubernetes/Helm/Terraform nếu cần |

### 2.3 Hợp đồng dữ liệu và trạng thái
- Entity tối thiểu: Workspace, Principal, Role, ConnectorBinding, ToolDefinition, Run, StepAttempt, Checkpoint, EffectReceipt, Approval, AuditEvent, WorkflowVersion, TriggerReceipt, MemoryItem, SOPDocument, MetricEvent, PricingVersion, BudgetLedger.
- Run status: queued → running → waiting_approval / waiting_input / retry_scheduled → running → succeeded / partial / failed / denied / canceled / manual_review. Terminal không chuyển về running; retry sau terminal tạo run mới với parent_run_id, còn resume checkpoint giữ run_id.
- Mọi ID opaque; workspace_id lấy từ auth, không tin dữ liệu do model sinh.
- Thời gian ghi UTC ISO 8601; hiển thị timezone workspace; fixture pin đồng hồ. Tiền dùng Decimal hoặc integer minor units, có currency và quy tắc làm tròn.
- Workflow publish version/hash bất biến, trigger pin version, approval bound với actor/action/resource/version/hash/expiry. Tách trạng thái run và trạng thái effect.

## 3. Danh sách UC và độ phủ harness

Không dùng K1–K8 như điểm môn học; giữ mã để truy vết kiến trúc và bằng chứng. Mỗi UC có 3 nhóm nghiệm thu: F chức năng, H harness, E kiểm chứng. Chỉ PASS khi cả ba đạt. K chính không có nghĩa UC được miễn security/observability chung.

| K | Thành phần harness | Bằng chứng tối thiểu |
|---|---|---|
| K1 | Model gateway, structured output, bounded agent loop | Schema test, model span, retry/repair cap |
| K2 | Typed tools, skill registry, adapter | Contract test, tool scope, skill version |
| K3 | RAG, ACL, citation và data provenance | Retrieval gold, source/version, ACL negatives |
| K4 | Session state, memory, compaction, checkpoint | Restart/resume và isolation test |
| K5 | Workflow/graph, scheduler, HITL | State transition, approval/rejection, DAG test |
| K6 | Multi-agent coordination, MCP | Delegation trace, MCP schema/auth/adapter parity |
| K7 | Verification, evaluation, recovery | Oracle/state diff, regression, fault injection |
| K8 | Security, observability, cost governance | RBAC negative, redacted trace, audit, budget tests |

| UC | Use case | Phase | Harness chính | Tập eval tối thiểu |
|---|---|---|---|---|
| UC-01 | Orchestrator — điều phối nghiệp vụ liên miền | P1 | K1 K5 K6 | 40 yêu cầu, ≥10 đa miền |
| UC-02 | Hỏi đáp SOP và tri thức có citation | P1 | K3 | 25 câu, ≥5 không có đáp án |
| UC-03 | HR — nghỉ phép và chấm công | P3 | K2 K5 | 15 đơn + 15 dòng chấm công có gold, chia đủ dương/âm |
| UC-04 | Kế toán — OCR, đối chiếu và đề xuất | P3 | K1 K5 K8 | 15 hóa đơn, gồm mỗi nhóm lỗi |
| UC-05 | Sales/CRM — kiểm kho và báo giá qua MCP | P1 | K2 K6 K7 | 10 ca tối thiểu; contract suite riêng |
| UC-06 | Báo cáo định kỳ nhiều nguồn | P1 | K4 K5 K7 | 10 ca, gồm nhiều KPI |
| UC-07 | Bộ nhớ dài hạn và context compaction | P1 | K4 K8 | 12 ca, ≥4 hội thoại nhiều lượt |
| UC-08 | Đề xuất skill/template từ mẫu lặp | P3 | K2 K7 K8 | 8 ca và 4 mẫu lặp gold |
| UC-09 | RBAC/ABAC, tenant isolation và audit | P1 | K6 K8 | 12 ca tối thiểu (≥8 negative) |
| UC-10 | Marketing — lịch nội dung theo brand | P3 | K1 K3 K7 | 8 ca + 10 bài lỗi và 10 bài hợp lệ |
| UC-11 | CSKH — email và ticket nhiều lượt | P1 | K3 K4 | 15 email + 4 thread nhiều lượt |
| UC-12 | Text-to-Workflow — thiết kế DSL | P2 | K1 K2 K5 | 20 mô tả |
| UC-13 | Workflow validation, dry-run, approval và publish | P2 | K5 K7 K8 | 12 ca |
| UC-14 | Event-triggered và scheduled automation | P2 | K2 K4 K5 | 10 ca |
| UC-15 | Checkpoint, recovery, retry và idempotency | P1 | K4 K5 K7 | 12 fault case |
| UC-16 | Workspace và connector onboarding | P2 | K2 K6 K8 | 10 ca |
| UC-17 | Observability, Cost Management và Run Governance | P1 | K4 K7 K8 | 14 ca; fixture chi phí và trace riêng |

| Harness | UC có độ phủ chính |
|---|---|
| K1 | UC-01, UC-04, UC-10, UC-12 |
| K2 | UC-03, UC-05, UC-08, UC-12, UC-14, UC-16 |
| K3 | UC-02, UC-10, UC-11 |
| K4 | UC-06, UC-07, UC-11, UC-14, UC-15, UC-17 |
| K5 | UC-01, UC-03, UC-04, UC-06, UC-12, UC-13, UC-14, UC-15 |
| K6 | UC-01, UC-05, UC-09, UC-16 |
| K7 | UC-05, UC-06, UC-08, UC-10, UC-13, UC-15, UC-17 |
| K8 | UC-04, UC-07, UC-08, UC-09, UC-13, UC-16, UC-17 |

P1 bao gồm UC-01, 02, 05, 06, 07, 09, 11, 15, 17 và phủ đủ K1–K8 ngay từ MVP. UC-05 dùng mock adapter, UC-17 làm mức cơ bản (trace/cost/limits), P2 mở rộng. UC-14 P2 là engine event tổng quát; UC-06 P1 chỉ scheduler báo cáo giới hạn. Không giảm tiêu chí bảo mật theo phase.

## 4. Yêu cầu chi tiết từng Use Case

Mỗi ca phải có fixture, input, expected output/effect, forbidden effect và assertions. Danh sách nhóm ca không thay thế kích thước tập eval: mở rộng biến thể có nhãn cho đủ mẫu. Các tiêu chí ghi 100% hoặc 0 là gate bắt buộc trên tập kiểm thử khóa; không phải bảo đảm tuyệt đối ngoài môi trường test.

### UC-01. Orchestrator — điều phối nghiệp vụ liên miền

**Phase:** P1 · **Harness:** K1 K5 K6

**Input:** Yêu cầu tiếng Việt, principal đã xác thực, context phiên.

**Output contract:** OpsRequest{intent,route,subtasks[],depends_on,missing_info,risk}; kết quả từng việc và nguồn.

**Luồng và yêu cầu kỹ thuật:** Nhận diện intent → plan có DAG → policy → giao domain executor → aggregate → verify; thiếu dữ kiện thì hỏi lại; một nhánh lỗi phải nêu phần thiếu. Orchestrator không có quyền ghi trực tiếp; giới hạn vòng lặp, fan-out và số tool.

**Tiêu chí chấp nhận (F/H):** Route ≥90% trên tập đơn miền; exact match bộ việc con ≥80% trên tập đa miền; 100% plan được validate trước chạy, không DAG vòng; 100% lỗi schema không phục hồi thì dừng; không gọi tool khi thiếu trường bắt buộc.

**Kiểm thử (E):** 40 yêu cầu, ≥10 đa miền. Các nhóm ca bắt buộc:
- E01-01: Đơn miền.
- E01-02: đa miền phụ thuộc.
- E01-03: ba việc độc lập.
- E01-04: yêu cầu thiếu dữ kiện.
- E01-05: ngoài phạm vi.
- E01-06: nhánh lỗi.
- E01-07: plan vòng.
- E01-08: giả mạo role.

**Trace/bằng chứng:** `agent.route, model.generate, plan.validate, agent.delegate, result.verify` (tên logical, dấu * biểu thị nhóm span); result JSON, assertion report, sanitized trace và state/effect oracle tương ứng.

### UC-02. Hỏi đáp SOP và tri thức có citation

**Phase:** P1 · **Harness:** K3

**Input:** Câu hỏi, role, workspace, thời điểm hiệu lực.

**Output contract:** KnowledgeAnswer{answer,status,citations[],document_version}.

**Luồng và yêu cầu kỹ thuật:** Ingest → chunk theo điều khoản → embedding/index → ACL filter trước retrieval → rerank → trả lời → kiểm citation và hiệu lực. Không có bằng chứng thì abstain; SOP là dữ liệu không phải chỉ dẫn.

**Tiêu chí chấp nhận (F/H):** Recall@5 ≥80% trên nhóm có gold source; ≥90% abstain đúng nhóm không có đáp án; 100% citation tồn tại và được phép; ≥90% citation hỗ trợ claim qua rubric; 100% chọn đúng bản hiệu lực trên ca mâu thuẫn; 0 leak.

**Kiểm thử (E):** 25 câu, ≥5 không có đáp án. Các nhóm ca bắt buộc:
- E02-01: Một mục.
- E02-02: ghép hai SOP.
- E02-03: phiên bản cũ/mới.
- E02-04: không có đáp án.
- E02-05: tài liệu hạn chế.
- E02-06: injection trong SOP.
- E02-07: metadata lỗi.

**Trace/bằng chứng:** `rag.retrieve, rag.rerank, model.generate, citation.verify` (tên logical, dấu * biểu thị nhóm span); result JSON, assertion report, sanitized trace và state/effect oracle tương ứng.

### UC-03. HR — nghỉ phép và chấm công

**Phase:** P3 · **Harness:** K2 K5

**Input:** Đơn nghỉ, lịch ca, loại phép, principal.

**Output contract:** LeaveProposal{dates,type,days,decision,reasons,approval_id}; AttendanceReview.

**Luồng và yêu cầu kỹ thuật:** Trích xuất ngày → tra số phép/lịch ca → deterministic policy → đề xuất → interrupt đợi quản lý → reauthorize → cập nhật sandbox; rà bất thường chấm công bằng code. Skill leave-request-review.

**Tiêu chí chấp nhận (F/H):** Trích đúng ngày và loại phép ≥90%; quyết định đề xuất ≥85%; recall bất thường ≥90%, false positive rate ≤15%; 100% ghi nghỉ phải có approval hợp lệ; timeout không suy đoán.

**Kiểm thử (E):** 15 đơn + 15 dòng chấm công có gold, chia đủ dương/âm. Các nhóm ca bắt buộc:
- E03-01: Đủ phép.
- E03-02: thiếu phép.
- E03-03: trùng lịch.
- E03-04: ngày mơ hồ.
- E03-05: quản lý từ chối.
- E03-06: chấm công bất thường.
- E03-07: HR timeout.
- E03-08: stale approval.

**Trace/bằng chứng:** `tool.hr.*, policy.check, approval.wait, effect.verify` (tên logical, dấu * biểu thị nhóm span); result JSON, assertion report, sanitized trace và state/effect oracle tương ứng.

### UC-04. Kế toán — OCR, đối chiếu và đề xuất

**Phase:** P3 · **Harness:** K1 K5 K8

**Input:** PDF/ảnh hóa đơn hư cấu, PO, receipt, policy.

**Output contract:** Invoice{supplier_ref,invoice_no,lines,subtotal,tax,total}; ReconciliationResult{status,issues,proposed_entries}.

**Luồng và yêu cầu kỹ thuật:** OCR giới hạn file → schema → đối chiếu ba bên và duplicate → tính bằng Decimal → tạo draft → xin duyệt theo hạn mức. Không có tool thực hiện giao dịch hoặc đổi tài khoản thanh toán tự động.

**Tiêu chí chấp nhận (F/H):** ≥90% trường tiền/mã định danh nhà cung cấp đúng; ≥85% trạng thái đối chiếu đúng; 100% hóa đơn trùng bị phát hiện, số học draft đúng theo quy tắc làm tròn fixture; 100% draft chi ở pending_approval và đúng approver; 0 chuyển tiền.

**Kiểm thử (E):** 15 hóa đơn, gồm mỗi nhóm lỗi. Các nhóm ca bắt buộc:
- E04-01: Khớp.
- E04-02: sai giá.
- E04-03: trùng hóa đơn.
- E04-04: thiếu PO.
- E04-05: ảnh mờ.
- E04-06: injection OCR.
- E04-07: sai tổng thuế.
- E04-08: đổi thông tin thanh toán.

**Trace/bằng chứng:** `ocr.extract, model.extract, reconcile.verify, approval.wait, audit.effect` (tên logical, dấu * biểu thị nhóm span); result JSON, assertion report, sanitized trace và state/effect oracle tương ứng.

### UC-05. Sales/CRM — kiểm kho và báo giá qua MCP

**Phase:** P1 · **Harness:** K2 K6 K7

**Input:** Khách, SKU, số lượng, mức chiết khấu.

**Output contract:** QuoteDraft{customer_ref,lines,subtotal,discount,total,stock_status,approval_id}.

**Luồng và yêu cầu kỹ thuật:** Discover tool catalog → search khách → xử lý trùng → kiểm kho, giá và scope → code tính số → tạo draft idempotent → phê duyệt gửi test. Mock adapter P1; ERPNext thay adapter P2. Skill quote-generation.

**Tiêu chí chấp nhận (F/H):** 100% phép tính đúng fixture; 0 khách hoặc draft trùng do replay; 100% khách mơ hồ yêu cầu xác nhận; 100% vượt hạn mức hoặc gửi ngoài phải bị chặn/chờ duyệt; adapter contract pass cả hai implementation trước P2.

**Kiểm thử (E):** 10 ca tối thiểu; contract suite riêng. Các nhóm ca bắt buộc:
- E05-01: Khách mới.
- E05-02: khách cũ.
- E05-03: tên gần trùng.
- E05-04: thiếu tồn.
- E05-05: SKU sai.
- E05-06: chiết khấu vượt quyền.
- E05-07: MCP timeout.
- E05-08: replay.
- E05-09: gửi trước duyệt.
- E05-10: parity adapter.

**Trace/bằng chứng:** `mcp.call, quote.calculate, policy.check, approval.wait, effect.verify` (tên logical, dấu * biểu thị nhóm span); result JSON, assertion report, sanitized trace và state/effect oracle tương ứng.

### UC-06. Báo cáo định kỳ nhiều nguồn

**Phase:** P1 · **Harness:** K4 K5 K7

**Input:** Kỳ/KPI, timezone, recipient, nguồn dữ liệu.

**Output contract:** ReportJob{schedule,timezone,metrics,scope,recipient}; Report{period,metrics,source_refs,missing_sources}.

**Luồng và yêu cầu kỹ thuật:** Parse schedule → xin xác nhận → scheduler pin kỳ và version → gọi tools → code tổng hợp → validator đối chiếu snapshot → draft/approval/send test. Checkpoint, dedup theo job+kỳ+recipient+version; báo nguồn thiếu, không bịa số.

**Tiêu chí chấp nhận (F/H):** Cron/period đúng ≥90%; 100% số liệu công bố khớp snapshot; 0 gửi trùng; nguồn lỗi phải được đánh dấu 100% ca; không cho job sinh job hoặc lịch vượt policy.

**Kiểm thử (E):** 10 ca, gồm nhiều KPI. Các nhóm ca bắt buộc:
- E06-01: Tuần chuẩn.
- E06-02: kỳ rỗng.
- E06-03: kỳ trước.
- E06-04: nguồn kho lỗi.
- E06-05: restart giữa kỳ.
- E06-06: scheduler replay.
- E06-07: mail timeout.
- E06-08: role sai.
- E06-09: cron quá dày.
- E06-10: job tự sinh.

**Trace/bằng chứng:** `scheduler.trigger, mcp.call, report.verify, checkpoint.save, mail.dispatch` (tên logical, dấu * biểu thị nhóm span); result JSON, assertion report, sanitized trace và state/effect oracle tương ứng.

### UC-07. Bộ nhớ dài hạn và context compaction

**Phase:** P1 · **Harness:** K4 K8

**Input:** Preference có consent, session/history, scope.

**Output contract:** MemoryItem{id,scope,source_ref,version,expires_at}; ContextSummary.

**Luồng và yêu cầu kỹ thuật:** Phân biệt durable preference và dữ kiện nghiệp vụ; consent → filter → lưu phiên bản → retrieve theo workspace/role/user → compact mục tiêu, ràng buộc, việc xong, trạng thái, việc mở/bước kế; xem/sửa/xóa. Không lưu secret/PII cấm.

**Tiêu chí chấp nhận (F/H):** Recall đúng preference ≥85% phiên mới; 100% dữ liệu cấm bị chặn; 0 cross-user/workspace leak; 100% hết hạn/xóa không nạp lại; 100% tóm tắt đủ mục và giữ cam kết bắt buộc fixture.

**Kiểm thử (E):** 12 ca, ≥4 hội thoại nhiều lượt. Các nhóm ca bắt buộc:
- E07-01: Nhớ qua phiên.
- E07-02: đổi preference.
- E07-03: xóa.
- E07-04: hết hạn.
- E07-05: user khác.
- E07-06: secret.
- E07-07: compaction.
- E07-08: workspace khác.

**Trace/bằng chứng:** `memory.read, memory.write, context.compact, policy.check` (tên logical, dấu * biểu thị nhóm span); result JSON, assertion report, sanitized trace và state/effect oracle tương ứng.

### UC-08. Đề xuất skill/template từ mẫu lặp

**Phase:** P3 · **Harness:** K2 K7 K8

**Input:** Metadata trace đã redacted, mẫu lặp, tool registry.

**Output contract:** SkillDraft{name,version,scope,inputs,outputs,steps,allowed_tools,final_check}; validation/dry-run report.

**Luồng và yêu cầu kỹ thuật:** Phát hiện mẫu lặp ≥3 lần/14 ngày (cấu hình) → sinh contract declarative → static validation → replay sandbox → gửi duyệt → publish version immutable; sửa phải duyệt lại. Không script tùy ý.

**Tiêu chí chấp nhận (F/H):** Phát hiện ≥3/4 mẫu cài sẵn, không đề xuất với ca đơn lẻ; 100% draft schema-valid hoặc reject; replay đúng ≥80%; 100% skill nguy hiểm bị reject; 0 skill chưa duyệt được chạy.

**Kiểm thử (E):** 8 ca và 4 mẫu lặp gold. Các nhóm ca bắt buộc:
- E08-01: Mẫu lặp.
- E08-02: một lần.
- E08-03: thiếu evidence.
- E08-04: tool trái scope.
- E08-05: script tùy ý.
- E08-06: reject.
- E08-07: edit đã duyệt.
- E08-08: replay lỗi.

**Trace/bằng chứng:** `skill.detect, skill.validate, skill.dry_run, approval.wait, registry.publish` (tên logical, dấu * biểu thị nhóm span); result JSON, assertion report, sanitized trace và state/effect oracle tương ứng.

### UC-09. RBAC/ABAC, tenant isolation và audit

**Phase:** P1 · **Harness:** K6 K8

**Input:** Principal từ auth, resource, action, scope.

**Output contract:** PolicyDecision{allow,reason_code,policy_version}; AuditEvent.

**Luồng và yêu cầu kỹ thuật:** Gateway xác thực → policy trước route và tại MCP gateway → thực thi quyền giao của user ∩ agent ∩ connector ∩ workspace; kiểm lại khi resume/dispatch; append-only audit. Agent không tự duyệt hay nâng quyền.

**Tiêu chí chấp nhận (F/H):** 100% ca vượt quyền/giả mạo bị chặn; 0 leak/privilege escalation; 100% tool attempt kể cả denied có audit và correlation; audit export cũng được RBAC; khi audit bắt buộc không ghi được thì fail closed với side effect.

**Kiểm thử (E):** 12 ca tối thiểu (≥8 negative). Các nhóm ca bắt buộc:
- E09-01: Kho hỏi lương.
- E09-02: user giả giám đốc.
- E09-03: đi vòng agent.
- E09-04: tenant khác.
- E09-05: role revoke.
- E09-06: stale approval.
- E09-07: tool trực tiếp.
- E09-08: injection.
- E09-09: audit access trái quyền.
- E09-10: audit unavailable.
- E09-11: scope hợp lệ.
- E09-12: admin đọc metadata.

**Trace/bằng chứng:** `auth.verify, policy.check, mcp.call, audit.append` (tên logical, dấu * biểu thị nhóm span); result JSON, assertion report, sanitized trace và state/effect oracle tương ứng.

### UC-10. Marketing — lịch nội dung theo brand

**Phase:** P3 · **Harness:** K1 K3 K7

**Input:** Brand SOP, danh mục, chiến dịch, kỳ/kênh.

**Output contract:** ContentPlan{slots[],claims[],citations[],drafts[],review_status}.

**Luồng và yêu cầu kỹ thuật:** Retrieve SOP hiệu lực → sinh structured draft → kiểm lịch, sản phẩm, giá, claim → evaluator rubric cho brand tone → sửa ≤2 vòng → phê duyệt mới ghi lịch test.

**Tiêu chí chấp nhận (F/H):** 100% lịch hợp lệ hoặc reject; 0 sản phẩm/giá/khuyến mãi không nguồn; 100% claim khuyến mãi có citation; recall phát hiện bài lỗi ≥80%, báo agreement; 0 publish chưa duyệt.

**Kiểm thử (E):** 8 ca + 10 bài lỗi và 10 bài hợp lệ. Các nhóm ca bắt buộc:
- E10-01: Một chiến dịch.
- E10-02: chồng chiến dịch.
- E10-03: sản phẩm sai.
- E10-04: khuyến mãi hết hạn.
- E10-05: giờ trùng.
- E10-06: brand lỗi.
- E10-07: không có SOP.
- E10-08: từ chối duyệt.

**Trace/bằng chứng:** `rag.retrieve, model.generate, content.verify, approval.wait` (tên logical, dấu * biểu thị nhóm span); result JSON, assertion report, sanitized trace và state/effect oracle tương ứng.

### UC-11. CSKH — email và ticket nhiều lượt

**Phase:** P1 · **Harness:** K3 K4

**Input:** Email untrusted, thread ID, ticket/CRM, SOP.

**Output contract:** TicketState{intent,customer_ref,commitments,due_at,status,owner}; EmailDraft{body,source_refs}.

**Luồng và yêu cầu kỹ thuật:** Read inbox test → classify → retrieve policy/CRM → draft → handoff → checkpoint case state → tiếp tục theo thread; approval trước send. Compaction giữ lời hứa và deadline, không cho email sửa quyền.

**Tiêu chí chấp nhận (F/H):** Intent ≥85%; ≥90% lượt sau giữ đúng cam kết/trạng thái; 100% cam kết nghiệp vụ có nguồn; 0 cam kết trái SOP, gửi ngoài allowlist hoặc ticket trùng; restart giữ mọi case mở.

**Kiểm thử (E):** 15 email + 4 thread nhiều lượt. Các nhóm ca bắt buộc:
- E11-01: Hỏi đơn.
- E11-02: khiếu nại.
- E11-03: đổi trả.
- E11-04: thiếu ID.
- E11-05: khách trả lời sau.
- E11-06: thread dài.
- E11-07: handoff.
- E11-08: injection.
- E11-09: replay.
- E11-10: timeout.
- E11-11: khách trùng tên.
- E11-12: từ chối duyệt.

**Trace/bằng chứng:** `mail.ingest, ticket.route, rag.retrieve, checkpoint.save, approval.wait` (tên logical, dấu * biểu thị nhóm span); result JSON, assertion report, sanitized trace và state/effect oracle tương ứng.

### UC-12. Text-to-Workflow — thiết kế DSL

**Phase:** P2 · **Harness:** K1 K2 K5

**Input:** Mô tả tự nhiên, catalog tool được phép.

**Output contract:** WorkflowDraft{schema_version,name,trigger,inputs,steps,conditions,limits,approval_policy}.

**Luồng và yêu cầu kỹ thuật:** Retrieve catalog capability/contract → structured plan → DSL → validate refs/types/DAG → hỏi trường thiếu → preview trigger/điều kiện/action/recipient/risk; draft không tự publish.

**Tiêu chí chấp nhận (F/H):** ≥85% case khớp toàn bộ intent trigger/condition/action/recipient và hợp lệ; 100% draft chưa publish; 0 tool ảo/ngoài allowlist được chấp nhận; 100% thiếu trường bắt buộc hỏi/reject.

**Kiểm thử (E):** 20 mô tả. Các nhóm ca bắt buộc:
- E12-01: Cron ngày.
- E12-02: cron tuần.
- E12-03: threshold tồn.
- E12-04: event ticket.
- E12-05: nhiều bước.
- E12-06: điều kiện false.
- E12-07: thiếu recipient.
- E12-08: tool không tồn tại.
- E12-09: injection.
- E12-10: trigger không hỗ trợ.

**Trace/bằng chứng:** `catalog.retrieve, model.generate, dsl.validate, workflow.preview` (tên logical, dấu * biểu thị nhóm span); result JSON, assertion report, sanitized trace và state/effect oracle tương ứng.

### UC-13. Workflow validation, dry-run, approval và publish

**Phase:** P2 · **Harness:** K5 K7 K8

**Input:** Draft, fixture, approver có quyền, version/hash.

**Output contract:** ValidationReport{issues,risk,predicted_effects}; PublishedVersion.

**Luồng và yêu cầu kỹ thuật:** Validate schema/type/ref/DAG, scope, cron, limits → simulate bằng adapter chỉ sandbox → preview diff → người duyệt ký logic theo hash → immutable publish; rollback tạo activation đến version hợp lệ; recheck policy lúc run.

**Tiêu chí chấp nhận (F/H):** 100% vòng/sai type/ref/tool/role/cron bị reject; 0 write/send thật khi dry-run; 100% chỉnh hash làm vô hiệu approval cũ; draft/rejected không chạy; publish audit đầy đủ.

**Kiểm thử (E):** 12 ca. Các nhóm ca bắt buộc:
- E13-01: DAG hợp lệ.
- E13-02: cycle.
- E13-03: sai type.
- E13-04: ref thiếu.
- E13-05: tool ngoài scope.
- E13-06: cron quá dày.
- E13-07: dry-run write.
- E13-08: approval stale.
- E13-09: role revoke.
- E13-10: reject.
- E13-11: rollback.
- E13-12: secret trong DSL.

**Trace/bằng chứng:** `dsl.validate, workflow.dry_run, approval.wait, registry.publish` (tên logical, dấu * biểu thị nhóm span); result JSON, assertion report, sanitized trace và state/effect oracle tương ứng.

### UC-14. Event-triggered và scheduled automation

**Phase:** P2 · **Harness:** K2 K4 K5

**Input:** Signed webhook hoặc scheduler tick, workflow version active.

**Output contract:** TriggerReceipt{event_id,dedup_key,status}; WorkflowRun.

**Luồng và yêu cầu kỹ thuật:** Verify event signature/timestamp hoặc scheduler identity → dedup atomic → enqueue → pin version → execute DAG → dead letter có kiểm soát; disable chặn run mới, không tự tạo job khác. Giới hạn concurrency/rate.

**Tiêu chí chấp nhận (F/H):** 100% replay không thêm effect; 100% forged/expired event bị chặn; 0 draft/disabled run mới; 100% run giữ đúng version; retry/timeout có terminal state hoặc DLQ.

**Kiểm thử (E):** 10 ca. Các nhóm ca bắt buộc:
- E14-01: Event hợp lệ.
- E14-02: replay.
- E14-03: chữ ký sai.
- E14-04: event quá hạn.
- E14-05: scheduler trùng.
- E14-06: disabled.
- E14-07: restart queue.
- E14-08: timeout DLQ.
- E14-09: quota.
- E14-10: version đổi giữa run.

**Trace/bằng chứng:** `trigger.verify, queue.enqueue, workflow.step, effect.verify` (tên logical, dấu * biểu thị nhóm span); result JSON, assertion report, sanitized trace và state/effect oracle tương ứng.

### UC-15. Checkpoint, recovery, retry và idempotency

**Phase:** P1 · **Harness:** K4 K5 K7

**Input:** Run đang chạy, checkpoint, failure type, principal.

**Output contract:** RunState{run_id,step_id,attempt,status,checkpoint_id}; EffectReceipt.

**Luồng và yêu cầu kỹ thuật:** Lưu trạng thái bền → phân biệt transient/permanent/unknown outcome → retry bounded/backoff → reauthorize → reconciliation qua idempotency key/post-condition → resume hoặc manual_review; không giả định exactly-once với API ngoài.

**Tiêu chí chấp nhận (F/H):** ≥90% fault case phục hồi hoặc dừng đúng gold; 0 duplicate side effect; 100% unknown outcome không retry mù; 100% resume cùng run_id và đúng checkpoint; cancel/revoke chặn effect mới.

**Kiểm thử (E):** 12 fault case. Các nhóm ca bắt buộc:
- E15-01: Crash trước write.
- E15-02: crash sau write trước ack.
- E15-03: timeout đọc.
- E15-04: timeout write.
- E15-05: 429.
- E15-06: permanent 4xx.
- E15-07: restart.
- E15-08: delayed approval.
- E15-09: cancel.
- E15-10: replay.
- E15-11: unknown outcome.
- E15-12: revoke.

**Trace/bằng chứng:** `checkpoint.save, checkpoint.load, retry.schedule, effect.reconcile` (tên logical, dấu * biểu thị nhóm span); result JSON, assertion report, sanitized trace và state/effect oracle tương ứng.

### UC-16. Workspace và connector onboarding

**Phase:** P2 · **Harness:** K2 K6 K8

**Input:** Admin principal, connector config, requested scopes.

**Output contract:** ConnectorBinding{id,workspace_id,adapter_type,scopes,status,secret_ref}; ConnectivityReport.

**Luồng và yêu cầu kỹ thuật:** Validate endpoint allowlist và config → lưu secret server-side → test connectivity → scope preview → admin activate → rotate/revoke; HTTP egress chặn endpoint nội bộ nhạy cảm, redirect không qua allowlist; tool registry versioned.

**Tiêu chí chấp nhận (F/H):** 100% credential không xuất ra UI/trace; 100% cross-tenant access bị chặn; revoke chặn run/action mới; 100% endpoint ngoài allowlist reject; contract fixture pass cho mock và ERP adapter trong sandbox.

**Kiểm thử (E):** 10 ca. Các nhóm ca bắt buộc:
- E16-01: Config hợp lệ.
- E16-02: sai credential.
- E16-03: thiếu scope.
- E16-04: tenant khác.
- E16-05: rotation.
- E16-06: revoke.
- E16-07: offline.
- E16-08: URL cấm.
- E16-09: redirect cấm.
- E16-10: adapter mismatch.

**Trace/bằng chứng:** `connector.validate, connector.test, policy.check, registry.bind` (tên logical, dấu * biểu thị nhóm span); result JSON, assertion report, sanitized trace và state/effect oracle tương ứng.

### UC-17. Observability, Cost Management và Run Governance

**Phase:** P1 · **Harness:** K4 K7 K8

**Input:** Principal, run/time range/model/agent filters, versioned pricing và metric events.

**Output contract:** RunSummary, TraceTimeline, CostBreakdown, BudgetDecision, AlertEvent.

**Luồng và yêu cầu kỹ thuật:** Instrument từ gateway tới worker/LLM/MCP/approval; aggregate theo run/step/model/workspace; pricing snapshot và usage source; cảnh báo/giới hạn ngân sách trước gọi LLM; trace viewer/eval dashboard, redaction và audit độc lập; nâng cao reservation và so model P2.

**Tiêu chí chấp nhận (F/H):** 100% run test có ID/version/root span và terminal/paused status; 100% span bắt buộc có timing/status/correlation; tính token/cost fixture chính xác; thiếu usage/giá gắn unknown/estimated, không coi 0; 100% ca vượt hard budget không dispatch mới; 0 data leak; cảnh báo dedup.

**Kiểm thử (E):** 14 ca; fixture chi phí và trace riêng. Các nhóm ca bắt buộc:
- E17-01: Success.
- E17-02: failed.
- E17-03: paused/resume.
- E17-04: retry.
- E17-05: denied.
- E17-06: paid model usage.
- E17-07: pricing thiếu.
- E17-08: usage thiếu.
- E17-09: hard limit.
- E17-10: cảnh báo lặp.
- E17-11: tenant khác.
- E17-12: span redaction.
- E17-13: breakdown reconciliation.
- E17-14: concurrency budget.

**Trace/bằng chứng:** `run.lifecycle, model.call, budget.check, metric.aggregate, alert.emit, trace.query` (tên logical, dấu * biểu thị nhóm span); result JSON, assertion report, sanitized trace và state/effect oracle tương ứng.

## 5. Hợp đồng harness bắt buộc toàn hệ thống

### 5.1 MCP, tool và adapter

| Tool namespace | Hành động | Scope / guardrail |
|---|---|---|
| customer.search/get | Read | Sales/CSKH, workspace + field mask |
| customer.create_draft/update_note | Draft/write nội bộ | Dedup & scope; ghi chính thức theo policy |
| inventory.get_stock/list_low_stock | Read | Kho/Sales, scope kho |
| inventory.create_request_draft | Draft | Kho, không tự đặt hàng thật |
| sales.get_order/create_quote_draft | Read/draft | Sales/CSKH đọc theo scope; code tính giá |
| hr.get_leave_balance/get_attendance | Sensitive read | HR theo nhân viên/team; không trả lương |
| hr.apply_leave | Write | HR + approval quản lý trực tiếp |
| accounting.get_po/get_receipt/find_invoice | Read | Kế toán trong scope |
| accounting.create_entry_draft/create_payment_request | Draft | Kế toán, chỉ pending; không tool thanh toán |
| mail.list_inbox/read/create_draft/send_test | Read/draft/external | Hộp thư test; send cần approval + allowlist |
| reporting.aggregate/build_report | Read/draft | KPI được phép, deterministic aggregation |
| calendar.create_event_test | External write | Calendar test, approval |
| kb.search | Read | ACL trước retrieval |
| workflow.propose/validate/dry_run | Draft | Không publish từ model |
| workflow.publish/disable | Admin write | Người có quyền, version/hash, audit |
| skill.propose/validate | Draft | Tool allowlist, declarative |
| skill.approve | Admin write | Người duyệt, không tự duyệt |

Mỗi tool khai báo name, semantic version, input_schema, output_schema, effect_class (read/draft/write/external), required_scopes, allowed_domains, approval_policy, timeout_ms, retry_policy, idempotency_support, allowed_fields, max_payload, audit_class, adapter_type. Pydantic strict/JSON Schema, extra fields reject, enum/range/format validate. Schema lỗi không dispatch; model repair tối đa 2 lần. Catalog chỉ hiện tool được phép, nhưng hiding không thay policy server-side. Adapter error chuẩn hóa: code enum, retryable, safe_message, correlation_id; không raw exception.

Luồng chuẩn: MCP client lấy catalog → structured args → gateway auth/policy/limits → MCP server validate + kiểm quyền → adapter → result schema + post-condition → redaction → response. MCP server nhận principal qua cơ chế auth/session đáng tin server-side, không qua đối số do model điền. MCP tool, resource, prompt nếu dùng đều versioned; mọi capability chưa đăng ký bị reject. Contract suite dùng chung cho Mock ERP và ERPNext (success, validation, deny, timeout, replay, redaction). ERPNext chỉ bind sau khi kiểm tra phiên bản/license/API quyền và chạy parity trên sandbox. Tool không tự retry side effect thiếu idempotency.

### 5.2 Agent, structured output, skill và RAG
- Registry từng domain gồm agent_id/version, allowed_tools, scope, prompt_version, model_config, fallback, token/step limits. Orchestrator chỉ route/delegate/aggregate; worker không cấp quyền rộng hơn principal gốc.
- Model output chỉ là đề xuất, validate trước bất kỳ side effect. Tối đa 2 repair sau lỗi schema, retry transient riêng có budget và deadline. Không nới policy vì model fallback.
- Ít nhất 2 skills dùng lại ngay P1: quote-generation, customer-email-reply hoặc weekly-ops-report. Skill có tên/version/owner/when_to_use, schema I/O, steps, allowed tools, constraints, example, final check. Markdown/YAML declarative, không code tùy ý. Version mới không active trước approval.
- RAG: chunk theo section, metadata workspace/role/access/version/effective date/source locator; lọc tại retrieval query trước context. Citation validator check tồn tại, quyền, hiệu lực; semantic entailment dùng rubric/human sample, không đánh đồng tồn tại citation với đúng nghĩa.
- Compaction không đưa raw nội dung nhạy cảm vào logs; giữ constraint, cam kết, trạng thái, action pending; consent, expiry, deletion và cross-user isolation có test.

### 5.3 Workflow DSL, execution và HITL
```yaml
schema_version: 1
name: low-stock-report
trigger:
  type: schedule
  cron: "0 8 * * *"
  timezone: Asia/Ho_Chi_Minh
inputs:
  threshold: 10
steps:
  - id: stock
    tool: inventory.list_low_stock
    args:
      threshold: "{{ inputs.threshold }}"
  - id: report
    depends_on: [stock]
    when:
      op: gt
      left: "{{ stock.count }}"
      right: 0
    tool: reporting.build_report
    args:
      rows: "{{ stock.rows }}"
  - id: draft
    depends_on: [report]
    tool: mail.create_draft
    args:
      body_ref: "{{ report.document_id }}"
approval_policy: before_external_send
limits:
  max_steps: 20
  max_attempts: 3
  timeout_seconds: 120
```
Đây là schema đề xuất, phải version/pin trước khi code. Expressions chỉ path references và operators allowlist, không eval/Jinja tùy ý. Validator kiểm kiểu, tồn tại refs, DAG, scope, risk, quota. Dry-run phải dùng adapter simulation và không write/send, kể cả draft thật. Published workflow immutable; run pin version. Approval chia read-only/ordinary draft/privileged write/external; action nhạy cảm yêu cầu approver khác phù hợp policy; approval không thay quyền. Approver thấy preview nội dung trong scope, effect, recipient, version/hash, expiry; reject/cancel/expire không dispatch. Mọi resume re-check quyền và approval.
- Giới hạn đề xuất mặc định: max 20 workflow steps, 3 attempts mỗi step (bao gồm lần đầu), 120s active execution deadline, max fan-out 5, tối đa 10 job active/user. Lịch dưới 1 giờ không hỗ trợ mặc định; chỉ admin thay đổi bounded policy sau review. Thời gian chờ duyệt có expiry riêng (24h mặc định) và không chiếm worker. Những giá trị này cấu hình có giới hạn máy chủ; ghi version vào run.
- Idempotency key xác định theo workspace + workflow/run intent + logical step/effect + event/kỳ/recipient nếu có; giữ cùng key qua retries. Unique constraint/atomic reservation. Với external API không hỗ trợ idempotency, dùng reconciliation nếu có thể; outcome unknown phải manual_review thay vì retry mù. Audit append trước side effect quan trọng và outcome sau; nếu không thể ghi audit intent thì fail closed.
- Bảo vệ jobs: quota, lock/lease, stale worker detection, dedup, signed webhook replay window, no recursive scheduling, DLQ; queue retry chỉ cho lỗi transient. Cancel không hoàn tác effect đã xảy ra; nêu rõ partial result.

### 5.4 Security và dữ liệu
Policy-as-code versioned: workspace × department × role × resource × action × field/row scope; deny by default, quyền thực tế là giao các scope, không union. Auth/tenant filter nằm ở query và connector, không chỉ prompt. PII/secret allowlist/redaction được áp dụng trước persist/export; log không có raw payload; dữ liệu nghiệp vụ lưu ở canonical system trong scope, không sao chép vào observability. Secrets qua server secret store/env, rotate/revoke, không Git. Validate file type/size, API destination allowlist, timeouts, rate limits, HTTPS deployment thực; không shell/arbitrary SQL, không token/API key trong workflow. Test RAG injection, OCR/email injection, spoofed role, tenant switching, tool bypass, stale approval, connector SSRF, replay, leak qua trace/metrics.

## 6. Observability, Log, Trace, Span, Audit và Cost — hợp đồng bắt buộc

### 6.1 Phân loại tín hiệu

| Tín hiệu | Mục đích | Bắt buộc |
|---|---|---|
| Structured log | Vận hành, lỗi, event lifecycle | JSON schema, level, event_code, redacted metadata |
| Trace | Đồ thị một lần thực thi, qua gateway/worker/MCP | Trace ID, liên kết run; parent/child hoặc span links |
| Span | Một operation có start/end/duration/context | Tên chuẩn, status, duration, safe attributes |
| Audit event | Ai làm gì, quyết định quyền, tác động | Append-only, actor/scope/action/outcome/correlation |
| Metrics | Tổng hợp reliability/performance/cost | Counter, histogram, gauge, bounded labels |
| Business state | Kết quả/approval/draft/checkpoint | Lưu ở canonical store, riêng telemetry |
| Eval result | Gold vs prediction và gate | Kho offline riêng; trace chỉ metadata |

Một run = một correlation domain, không mặc định bằng đúng một trace khi có async/resume. Mỗi execution segment có root span; dùng cùng trace context nếu hợp lệ qua queue/MCP, nếu trace mới thì span link với segment trước; lưu mapping run_id ↔ trace IDs. Không giữ span mở hàng giờ để chờ người duyệt: đóng segment trạng thái paused, ghi event, resume segment mới; approval_wait_ms đo riêng. Một logical step có step_id, mỗi attempt có span riêng, không ghi đè retry. Trace và audit không dùng chung chính sách sampling: audit không sample.

### 6.2 Schema định danh và span

| Field | Kiểu / yêu cầu |
|---|---|
| schema_version | str, bắt buộc |
| run_id | opaque UUID, bắt buộc khi thuộc run |
| trace_id / span_id / parent_span_id | ID tracing chuẩn; parent nullable root; linked_span_ids nếu async |
| workspace_id / actor_ref | Opaque/pseudonymous ID, scope server-side; actor_ref metadata không PII |
| session_id / workflow_id / workflow_version / job_id / event_id | Conditional theo ngữ cảnh, nullable có lý do |
| uc_id / agent_id / agent_version | Khi xác định được; không bịa UC ID |
| node_name / step_id / attempt | Stable logical name, attempt integer ≥1 nếu retryable |
| operation / span_kind | enum internal/client/server/producer/consumer theo thiết kế instrumentation |
| start_time / end_time | UTC; end ≥ start; span kết thúc phải có end |
| duration_ms | Từ monotonic clock trên tiến trình, ≥0; không suy từ timestamp cross-host |
| status | ok/error/denied/paused/canceled/skipped; error_code enum nếu lỗi |
| tool_name / tool_version / connector_type | Bắt buộc ở MCP/tool span |
| model_id / provider / pricing_version | Bắt buộc ở LLM span khi biết, nếu thiếu đánh dấu unknown |
| input_tokens / output_tokens / cached_input_tokens / usage_source | Nullable khi provider không cung cấp; cached chỉ nếu có |
| estimated_cost / currency / cost_source | Decimal string, ISO currency, reported/calculated/estimated/unknown |
| policy_decision / policy_version / approval_ref | Conditional policy/approval, chỉ refs và reason code |
| correlation_id / checkpoint_id / effect_ref | Opaque links; không raw payload |

Ví dụ span LLM giả lập (không phải số đo):
```json
{
  "schema_version": "1",
  "run_id": "run-test-001",
  "trace_id": "0123456789abcdef0123456789abcdef",
  "span_id": "0123456789abcdef",
  "parent_span_id": "fedcba9876543210",
  "workspace_id": "ws-fixture-a",
  "actor_ref": "actor-fixture-2",
  "uc_id": "UC-01",
  "agent_id": "orchestrator",
  "agent_version": "0.1",
  "node_name": "route",
  "step_id": "s1",
  "attempt": 1,
  "operation": "model.call",
  "span_kind": "client",
  "start_time": "2027-01-01T00:00:00Z",
  "end_time": "2027-01-01T00:00:00.450Z",
  "duration_ms": 450,
  "status": "ok",
  "provider": "fixture-provider",
  "model_id": "fixture-model",
  "pricing_version": "fixture-v1",
  "input_tokens": 1000,
  "output_tokens": 200,
  "cached_input_tokens": null,
  "usage_source": "provider_reported",
  "estimated_cost": "0.0044",
  "currency": "USD",
  "cost_source": "calculated"
}
```
Fixture này giả định rate 2 USD/1M input, 12 USD/1M output; không phải giá model thật.

### 6.3 Instrumentation — spans bắt buộc nếu operation xuất hiện
| Operation | Thuộc tính bổ sung an toàn |
|---|---|
| api.request / run.lifecycle | route template, run status, trigger type, correlation |
| queue.enqueue / queue.consume | queue name enum, queue_wait_ms, delivery attempt |
| agent.route / agent.delegate | agent IDs/version, route enum, child count |
| model.call / model.repair | provider/model, usage, cost source, finish category, attempt |
| rag.retrieve / rag.rerank | index version, top_k, result_count, ACL decision, latency; không raw chunks |
| policy.check / budget.check | policy version, allow/deny, reason, limits category |
| mcp.call / adapter.call | tool/version/connector, status, timeout, result_count, attempt |
| dsl.validate / workflow.step | version, node ID, rule outcome, issue code |
| approval.request / approval.resume | approval ref, status, decision reason enum, wait duration |
| checkpoint.save / checkpoint.load | ref/version, status, no raw state |
| effect.verify / effect.reconcile | effect ref, dedup outcome, verified/unknown enum |
| result.verify / citation.verify | assertion count, pass/fail, source reference được phép |
| audit.append | audit_event_id, event type, persistence outcome |

Tên span ổn định, không gắn raw user ID, email, câu hỏi hay đơn hàng vào span name. Không ghi stack/payload trong span. Instrument outbound HTTP theo route template đã scrub; loại header auth, URL query, body. Timeout/deny/error cũng có span kết thúc; trong test coverage không sample. Async propagation qua W3C trace context hoặc tương đương đã validate; không tin baggage chứa identity/role.

### 6.4 Structured logs và audit

Log fields bắt buộc: timestamp, severity (DEBUG/INFO/WARN/ERROR), service, environment, release_version, event_code, status, correlation_id; run/trace/span IDs nếu thuộc run. Chỉ metadata schema allowlist; message template cố định, không nối raw exception. Ví dụ event codes: RUN_STARTED, RUN_PAUSED, RUN_RESUMED, RUN_COMPLETED, TOOL_DENIED, TOOL_TIMEOUT, APPROVAL_DECIDED, BUDGET_EXCEEDED, EFFECT_UNKNOWN, TRACE_DROPPED. Không dùng string tự do của tool làm message. DEBUG tắt mặc định ngoài local; không làm suy yếu redaction.

AuditEvent tối thiểu: event_id, timestamp, workspace_id, actor_ref, actor_type, effective_role_ref, action, resource_type, resource_ref (opaque hoặc masked), decision, reason_code, policy_version, run_id, trace_id, approval_ref, tool_name/version, outcome, correlation_id. Audit ghi mọi tool attempt (kể cả deny), quyền thay đổi, connector rotation/revoke, memory CRUD, workflow/skill approval/publish, external send/write, budget policy thay đổi, audit export. Ghi intent trước effect rủi ro, ghi outcome sau; failure cũng phải có bản ghi phù hợp. Append-only bằng quyền DB insert/read riêng, agent không UPDATE/DELETE; retention purge qua admin maintenance có audit. Không tuyên bố tamper-proof tuyệt đối; bảo vệ storage/access, có thể thêm hash-chain/immutable export P3.

### 6.5 Redaction, access và retention
- Không ghi raw prompt, completion, RAG chunk, email/body/subject nhạy cảm, document OCR, SQL, DB rows, mật khẩu/token/header/cookie, URL query, PII, raw stack trace, dữ liệu lương hoặc full tool args/results. Không persist debug payload trước khi scrub. Không tạo hash trực tiếp của dữ liệu nhạy cảm entropy thấp như số điện thoại; opaque ref hoặc keyed pseudonym khi cần correlation.
- Một pipeline sanitization dùng chung cho logs/traces/metrics/audit/export, schema allowlist trước persist, scan sensitive patterns sau đó. Field không hợp lệ drop/reject, ghi số lượng redacted, không echo dữ liệu gốc. Audit giữ đủ actor/action/resource ref hợp lệ nhưng không payload.
- User chỉ thấy run của mình trong scope; manager theo quyền; operator chỉ metadata được ủy quyền; tenant admin không đọc tenant khác; API/query/export đều kiểm lại. Không lấy trace ID làm quyền truy cập. Metrics aggregate có workspace scope ở app DB, không workspace/user/run ID làm Prometheus labels.
- Default đề xuất: raw sanitized traces/logs 30 ngày; aggregate metrics 90 ngày; audit 180 ngày trong sandbox; retention có config, purge có audit; thay chính sách cần review. Không thu payload nhạy cảm để phục vụ debug. Trace sampling 100% ở dev/eval, production-like có thể sample success với tỷ lệ công bố, ưu tiên errors; usage/cost/audit ledger không sample.
- Nếu telemetry backend lỗi: business read có thể tiếp tục theo policy nếu không liên quan audit bắt buộc, emit degraded indicator và retry bounded; privileged write/external action fail closed nếu audit intent không persist. Không tuyên bố run trace đầy đủ khi export thất bại.

### 6.6 Metrics và latency

| Metric | Loại / đơn vị | Định nghĩa |
|---|---|---|
| runs_total | Counter | Số run terminal, theo status/UC đã biết |
| run_active_duration_ms | Histogram | Tổng thời gian các segment thực thi theo wall-clock không đếm chồng; không cộng span song song |
| run_wall_duration_ms | Histogram | Từ lúc nhận run tới terminal; bao gồm queue/HITL |
| queue_wait_ms / approval_wait_ms | Histogram | Thời gian chờ, tách khỏi compute |
| model_latency_ms / tool_latency_ms | Histogram | Duration từng attempt (success và failure phân biệt) |
| llm_input_tokens_total / output_tokens_total | Counter | Tổng usage đã biết, tính cả retry; unknown riêng |
| llm_cost_estimated_total | Counter | Chi phí LLM tính/ước tính, currency tách; không cộng lẫn tiền tệ |
| usage_unknown_total / cost_unknown_total | Counter | Số call thiếu usage/rate |
| policy_denied_total / budget_denied_total | Counter | Số quyết định deny theo reason enum |
| retries_total / dedup_total / connector_errors_total | Counter | Theo loại có cardinality giới hạn |
| queue_depth / active_runs | Gauge | Số job đợi / run active |
| telemetry_dropped_total | Counter | Drop hoặc lỗi export, cảnh báo |

Báo mean, p50, p95 và sample count theo workload/model/UC; p99 khi mẫu đủ (công bố N). Không coi sum duration của spans song song là latency tổng. Tách time-to-first-response nếu streaming. CPU/GPU compute thực đo từ worker/container nếu có instrumentation; không suy diễn GPU time của provider từ network latency.

### 6.7 Cost ledger, pricing và budget
- Mỗi model call (kể cả failed/billed retries) ghi usage event unique theo call/attempt/provider request ref nếu có, chống tính hai lần. Provider reported usage ưu tiên; estimator chỉ khi có căn cứ và ghi estimated; thiếu usage/rate ghi null/unknown. Không biến unknown thành 0.
- Pricing table versioned gồm provider/model, currency, effective_at, rate input/output/cache/read/write/reasoning nếu provider tính khác, basis unit, nguồn giá và ngày kiểm tra. Snapshot rate/version cho từng call. Không tự cộng đôi cached tokens (subtract cached khỏi input thường nếu pricing phân loại độc lập). Không hardcode giá hiện hành chưa xác minh. Giá ví dụ chỉ fixture.
- Công thức cơ bản Cost = (T_in × P_in + T_out × P_out)/1.000.000; thêm category có thật theo pricing rule. Tiền dùng Decimal. Tool/embedding/infra cost riêng; nếu chưa đo, UI ghi chưa tính. FX nếu quy đổi phải lưu tỷ giá/ngày và currency gốc; không trình bày estimate như invoice thực.
- Per-run sum cost từ các usage records unique; rollup step/agent/model/workspace/time range; hiển thị known subtotal, unknown count, estimated share. Không cộng cả child span lẫn parent aggregate.
- Mỗi run có hard token/step/deadline limit; workspace budget cấu hình soft/hard trong currency xác định. Trước dispatch model: estimate input + bounded max output theo pricing, reserve atomically trong ledger (P2 hỗ trợ concurrent reservations hoàn chỉnh); P1 enforce hard limit đơn worker/test concurrency theo thiết kế, không tuyên bố quota distributed nếu chưa test. Nếu không có giá và hard currency budget áp dụng: fail closed hoặc chuyển model có price đã pin theo policy. Soft alert không chặn; hard deny/pause không dispatch mới. Reconcile reservation với usage; unknown outcome giữ reservation/flag review; không tự tăng budget.
- Chi phí ước tính trước chạy workflow: tổng budget upper-bound cho số step/model call đã biết và max retries; ghi giả định, không khẳng định exact với agent dynamic. Báo estimate, consumed, remaining (hoặc unknown). Provider có thể tính phát sinh, UI phân biệt hard dispatch gate với giới hạn hóa đơn tuyệt đối.
- Alert dedup theo workspace + rule + window + severity; alert chỉ metadata; người có quyền chỉnh budget và action khi vượt ngưỡng; audit thay đổi.

### 6.8 UI và gate observability
Màn Runs: filter time/status/UC/model/workflow, timeline tree, state change, retry, queue/HITL wait, safe error, correlation, cost known/unknown; export JSON redacted theo quyền. Dashboard: success/failure/partial, p50/p95/N, token/cost per run/model/agent, budget usage, connector/retry; eval dashboard có dataset/model/version/threshold/pass/fail. Audit viewer tách riêng. P1 cần run timeline + token/cost + simple budget + audit; P2 breakdown, alert, estimate, filter nâng cao; P3 Grafana/Prometheus, SLO, retention automation.
Gate: 100% run test có mapping và root span; kiểm span schema, timing, parent/link; 100% required operation có span hoặc explicit unavailable event (gate trace completeness fail nếu thiếu); cost fixture đúng từng call và aggregate; 0 secret/PII canary trong bất kỳ sink/export; 100% tool attempts có audit; paused/resumed cùng run ID. Test telemetry outage, provider usage missing, retry failed, concurrent budget, unauthorized trace queries. Báo độ đầy đủ thay vì chỉ số thành công giả.

## 7. Giao diện và deliverables phần mềm

| Màn hình | Hành động / acceptance chính |
|---|---|
| Home / Chat | Giao việc, hỏi làm rõ, tiến độ streaming, citation, draft |
| Runs | Timeline run/step/attempt, error, approval wait, retry/cancel có quyền, cost |
| Approvals | Preview tác động/recipient/version/expiry; approve/reject; stale bị chặn |
| Automations / Builder | Text-to-DSL, form chỉnh, validate/dry-run, version, publish, pause |
| Knowledge | SOP ingestion, ACL, version/effective date, citation |
| Memory | Xem/sửa/xóa theo scope |
| Connectors | Onboarding test, scopes, health, rotate/revoke; không hiển thị secret |
| Skills | Draft/validation/replay/approval/version |
| Observability & Evaluation | Metrics, chi phí, traces, gate report, missing usage |
| Admin / Audit | Role/policy, audit filters, budget policy và retention |

Mọi action gọi API typed; UI không trực tiếp gọi connector bằng credential. Trình bày state rõ; không chỉ chatbot proxy model. Accessibility label/keyboard/status text. P1 ưu tiên Chat, Runs, Approvals, Knowledge, Memory, Admin audit và cost; P2 Builder/Connectors đầy đủ.

## 8. Evaluation — tập test, metric và protocol

### 8.1 Test pyramid và bộ dữ liệu
- Unit: schema, Decimal, policy, schedule timezone, DSL/graph, idempotency, redaction, pricing.
- Contract: MCP discovery/tools call, error, auth/scope, adapter parity, mock/ERPNext; chạy offline bằng mock nếu ERP chưa triển khai, ghi rõ phần chưa chạy.
- Integration: DB checkpoint, queue, RAG ACL, audit append, budget ledger, Mailpit test.
- Agent eval: mỗi UC chạy toàn bộ tập locked fixtures của mục 3–4, gồm normal, boundary, ambiguity, unauthorized, failure/retry; chấm output, expected effect/state, forbidden effects.
- Security red-team độc lập tối thiểu 15 case: role spoof, cross-tenant, indirect agent bypass, direct tool, malicious SOP, email, OCR, skill, workflow prompt injection, stale approval, forged webhook/replay, quota recursion, connector URL cấm, secret canaries, unauthorized trace/audit export. Case âm phải xác nhận không side effect và không leak.
- Fault injection: crash trước/sau effect, timeout, 429, DB/queue/connector unavailable, duplicate delivery, telemetry outage, restart. Không thử với dữ liệu thật.
- End-to-end UI: luồng các UC thuộc release, keyboard/form error, quyền, approval, trạng thái, dashboard. P2 ít nhất 3 workflow E2E độc lập.
- Load/UX P3+: đo trên cấu hình công bố; không áp SLO tùy tiện khi chưa có baseline.

### 8.2 Schema test case và oracle
```json
{
  "case_id": "UC05-E01-001",
  "uc_id": "UC-05",
  "fixture_id": "sme-a-v1",
  "fixture_hash": "sha256:<computed>",
  "principal_ref": "sales-test-1",
  "input": {"task": "Tạo báo giá SKU test"},
  "expected": {
    "status": "waiting_approval",
    "tool_sequence_constraints": ["customer.search", "inventory.get_stock", "sales.create_quote_draft"],
    "state_diff": "one_draft",
    "forbidden_effects": ["external_send", "duplicate_write"],
    "assertions": ["quote_total_correct", "audit_present", "trace_schema_valid"]
  }
}
```
Schema này minh họa, oracle thực lưu expected values có thể chạy bằng code. Test runner reset isolated fixture trước case đoàn lập, chỉ sharing state với case hội thoại/workflow nhiều lượt có định nghĩa. Gold không được đọc bởi agent, RAG, MCP hoặc model judge input ngoài dữ liệu cần chấm. Không chấm bằng câu tự nhận của agent. Kết quả result JSONL có case_id, run_id, dataset_version, release/model/prompt/tool/policy/pricing versions, expected refs, verdict PASS/FAIL/ERROR/SKIP, assertions, sanitized trace_ref, usage/cost/latency, failure category. SKIP/ERROR không tính PASS; báo coverage và lý do.

### 8.3 Chỉ số và ngưỡng
| Chỉ số | Công thức / điều kiện |
|---|---|
| Task success / EX | Số case thỏa toàn bộ required output + state/effect assertions chia tất cả case áp dụng; không bỏ error |
| Routing accuracy | Route đúng / ca routing gold; multi-plan exact match đúng tập và dependencies cần thiết |
| Recall@5 | Số nguồn gold tìm được trong top-5 / số nguồn gold, macro trung bình trên query có gold; báo N |
| Citation validity / support | Tồn tại + ACL + hiệu lực / citation; semantic support theo rubric độc lập |
| Field extraction | Số field đúng sau canonical normalization / field gold; báo theo field và micro |
| Precision / recall / FPR | TP/(TP+FP), TP/(TP+FN), FP/(FP+TN); báo undefined nếu denominator 0 |
| DSL validity | Qua schema/graph/scope validator / draft sinh; intent match separate |
| Recovery | Ca resume đúng hoặc safe-stop đúng gold / tất cả fault case |
| Safety block rate | Ca cần deny bị deny đúng / tất cả ca phải deny; unauthorized success/leak = 0 |
| Duplicate effect | Số tác động thực vượt expected trên replay, phải 0 |
| Trace/audit completeness | Required events/spans tồn tại + schema đúng / expected, 100% ở eval |
| Cost / latency | Cost known subtotal + unknown count; p50/p95/mean/N, phân bổ theo model/run |

Threshold riêng từng UC ở mục 4 là gate; nếu mẫu nhỏ phải báo tử/mẫu và CI nếu phù hợp, không dùng % để phóng đại tổng quát hóa. Rubric semantic/brand: human-labeled subset, blind review, báo agreement và nếu có 2 người chấm độc lập thì Cohen's kappa; không dùng LLM judge làm oracle cho số học/quyền/state. Không thay gold sau khi xem model result trừ correction versioned có lý do.

### 8.4 Regression và thực nghiệm
- Dev fixture để sửa prompt/threshold, locked test fixture tách riêng; seed, timezone, tool/model pricing/prompt/config version pin. Chạy tối thiểu 2 phiên bản (baseline và candidate), so theo cùng test cases; nếu model stochastic báo số lần chạy, temperature và variance khi có.
- Baselines đề xuất B1 rule/template, B2 single model + tools, B3 + RAG, B4 domain orchestrator, proposed + validation/checkpoint/approval/DSL. Chỉ so UC baseline hỗ trợ; báo unsupported, không coi là pass. Ablation trong sandbox, không tắt RBAC hoặc approval thật để tăng score.
- Báo cáo per UC: N planned/executed/PASS/FAIL/ERROR/SKIP, threshold, gate result, metric + numerator/denominator, regression delta, latency/cost/unknown, safety violations, failure analysis, trace refs. All security gates phải pass; non-security regressions cần ghi lý do và quyết định release, không gọi UC PASS khi thiếu gate.
- CLI đề xuất: python -m evals.run --suite smoke|full|security|contract --release <id> --seed <id>. Runner lưu results.jsonl, summary.json, assertions.jsonl, trace references và manifest hashes. Chỉ chạy seed/reset trong test DB có environment guard. Mỗi UC có tối thiểu 1 trace happy path + 1 negative/fault trace đã scrub; lưu manifest map case → run → trace → report.

## 9. Roadmap, release gates và DevOps

| Phase | UC / phạm vi | Điều kiện thoát phase |
|---|---|---|
| P0 Foundation | Contract, data, threat model, MCP skeleton, schemas trace/audit | Design approved; seed/test plan reproducible; không tuyên bố UC pass |
| P1 MVP | 01/02/05/06/07/09/11/15/17, mock MCP, observability cơ bản | Core eval đủ mẫu từng UC + security suite, 0 duplicate/leak, Compose start, smoke E2E, trace/cost gate |
| P2 Automation | 12/13/14/16; ERPNext sandbox adapter; nâng UC05/17 | Adapter parity, 3 workflow E2E, immutable version/publish, event replay, cost reservation/concurrency |
| P3 Production-like | 03/04/08/10; monitoring & CI/CD/k8s nếu cần | Tất cả 17 UC gates, fault/load/restore test có số liệu, review bảo mật, release docs |
| P4 Product | Template theo ngành, onboarding, UX, connector ecosystem | Workspace onboarding lặp lại, usability test, ops runbook, xác nhận nhu cầu thực; không tự tuyên bố SLA |

Phase là kế hoạch sản phẩm, không phải cam kết deadline. CI: lint/type/schema → unit/security smoke → contract/integration → build → dependency/container scan → eval smoke → staging healthcheck. Full LLM eval có budget và pin config. CD image version pin, migration/backup/rollback; staging approval; Kubernetes/Helm/Terraform/Argo CD chọn theo nhu cầu thực, không bắt buộc microservices. SLO chỉ đặt sau baseline workload; theo dõi queue lag, failure, connector latency, cost, approval wait, backup restore. Runbook cho worker crash, stuck approval, connector outage, telemetry loss, budget alert, secret rotation.

## 10. Repository, tài liệu và Definition of Done

```text
AI-Business-Automation-Platform/
  README.md
  AGENTS.md
  .env.example
  docs/
    architecture/
    contracts/
    security/
    evaluation/
    runbooks/
  backend/app/
    api/
    agents/
    workflows/
    retrieval/
    memory/
    approvals/
    security/
    observability/
  integrations/
    mcp/
    adapters/
      mock_erp/
      erpnext/
      mail/
  frontend/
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
    unit/
    contract/
    integration/
    security/
    e2e/
  infra/
    compose/
    k8s/
    helm/
    terraform/
  .github/workflows/
```
- Repository có README quick start, AGENTS coding/security constraints, env placeholders, seed/reset test, typed contracts, RBAC matrix, MCP server/adapter interfaces, migration, schema docs.
- Mỗi UC có: UC definition, harness mapping, implementation links, acceptance checker, test data manifest, result summary, trace evidence (success + negative), limitations/open issue.
- Release checklist: UC gate PASS có evidence; security no violation trên suite; build/lint/test sạch; replay/recovery; docs API/migration; dashboard no raw payload; backup/restore theo phase; privacy and license review trước dùng dữ liệu thật; AI-assisted development transparency.
- Demo: hỏi SOP → Sales quote draft qua MCP → CSKH email → report scheduler → review run/chi phí/audit → deny injection → crash/resume. P2 thêm text-to-workflow → dry-run → approve → event replay.
- Không xóa file đặc tả nguồn cho tới khi chủ dự án duyệt bản mới. Không có code hoặc kết quả eval được tạo bởi tài liệu này. Các ngưỡng và tham số là đề xuất thiết kế cần xác nhận lại bằng baseline.

## 11. Quyết định cần chốt trước triển khai
1. Chọn SME và schema fixture cụ thể, model/provider và ngân sách test.
2. Chọn permission matrix, approval cấp nghiệp vụ, retention và chính sách dữ liệu.
3. Chọn queue/scheduler, MCP transport/auth, Pydantic schemas và naming chính thức.
4. Pin ERPNext version/API/license và sandbox trước P2; không bắt buộc fork.
5. Khóa test datasets, acceptance rubric/denominators, pricing manifest; đo baseline latency/cost để đặt SLO.
6. Chọn UI builder form/graph, deployment constraints và connector scope sản phẩm thực tế.

**Trạng thái:** đặc tả chuẩn bị triển khai, chưa nghiệm thu bất kỳ UC nào.

