# Design Patterns & Enterprise Coding Standards

**Baseline V1 — 2027-01-01.** Các mẫu dưới đây chỉ minh họa (pseudocode/Python/TypeScript) trong tài liệu, chưa phải code ứng dụng. Chọn pattern theo vấn đề thực tế, không ép áp dụng toàn bộ.

## 1. Pattern catalog

| Pattern | Áp dụng | Tránh |
|---|---|---|
| Modular Monolith | Backend theo bounded context | Service riêng cho mỗi UC |
| Clean/Hexagonal (Ports & Adapters) | Tách application/domain khỏi DB/ERP/framework | Interface bọc mọi hàm |
| Dependency Injection / Composition Root | API/worker bootstrap, inject adapter/fake | Singleton mutable tenant state |
| Application Service / Command-Query | Submit run, approve, publish, query | CQRS hai DB/event sourcing MVP |
| Repository + Unit of Work | Run/approval/outbox aggregate | Generic CRUD che invariant/tenant |
| Adapter + Strategy | Mock/ERPNext, model provider, retrieval | Leak raw ERP schema vào domain |
| Factory / Registry | Connector binding, tool/skill versions | Dynamic import từ LLM |
| Supervisor + Graph | LangGraph route/execute/checkpoint | Free agent-to-agent loops |
| State Machine | Run/effect/approval/workflow | Status tùy tiện |
| Specification / Policy Chain | RBAC, ABAC, risk, budget, approval | Một allow override deny |
| Decorator / Middleware | Span, timeout, redaction, metrics | Bypass policy hoặc log raw |
| Transactional Outbox + Idempotent Consumer | DB commit → queue dispatch | Hứa exactly-once external effect |
| Retry + Timeout + Circuit Breaker | Transient connector failure | Retry deny/unknown effect mù |
| Saga / Compensation | Multi-effect workflow có compensation rõ | Coi email đã gửi là rollback được |
| Observer / Pub-sub | SSE run progress | Event làm transaction authority |
| Workflow Interpreter / DAG | JSON DSL đã validate/publish | eval(), arbitrary shell/script |
| Immutable Version / Snapshot | Workflow, SOP, policy, prompt, pricing | Sửa bản đã publish |
| Feature-based React | Feature UI/hooks, shared API | Global store mọi server state |

## 2. Ports & Adapters + DI (UC-05/16)

```python
class InventoryPort(Protocol):
    async def get_stock(self, ctx: TrustedContext, sku: SkuId) -> StockSnapshot: ...

class QuoteDraftService:
    def __init__(self, inventory: InventoryPort, policy: PolicyPort):
        self.inventory = inventory
        self.policy = policy

    async def inspect(self, ctx: TrustedContext, sku: SkuId) -> StockSnapshot:
        self.policy.require(ctx, "stock.read", sku)
        return await self.inventory.get_stock(ctx, sku)
```

Composition root injects MockInventoryAdapter hoặc ERPNextInventoryAdapter theo binding đã xác thực; runtime tool vẫn đi qua gateway/MCP. Adapter map canonical DTO, normalize error, timeout, credential scope; ctx không từ LLM. Test inject fake, parity cùng fixture. Domain tính giá/tồn bằng code/Decimal trước diễn giải.

## 3. Command + Unit of Work + Outbox (UC-01/14/15)

```python
def submit_run(command: SubmitRun, ctx: TrustedContext, uow: UnitOfWork):
    authorize(ctx, "run.create")
    with uow.transaction():
        prior = uow.runs.by_request_key(ctx.workspace_id, command.request_key)
        if prior:
            assert_same_payload_or_reject(prior, command)
            return prior.id
        run = Run.queued(ctx, command)
        uow.runs.add(run)
        uow.outbox.add(RunRequested(run.id))
    return run.id
```

DB unique constraint chống concurrent duplicate, handle conflict/re-read; request key bound workspace/action/hash. Dispatcher lease/claim, publish có thể lặp; worker claim run/version/lease. Không giữ transaction qua LLM/MCP call. Test crash trước commit, sau commit trước publish, sau publish trước ack.

## 4. Strategy + Registry + bounded Supervisor (UC-01/02/05/11)

```python
route = rule_router.try_route(request)
if route is None:
    route = model_gateway.route_bounded(request_context, budget)
plan = validate_plan(route, registered_executors, limits)
for step in dependency_order(plan):
    executor = registry.resolve(step.executor_id, step.version)
    execute_step_via_policy_and_gateway(executor, step, trusted_context)
```

LangGraph nodes/edges/state rõ, bounded loop và checkpoint. Registry allowlisted, không import động. Plan validate schema, tool/risk/dependency; clarify thiếu context. Parallel independent reads có cap, không fan-out side effects tùy tiện. Provider strategy tập trung usage/cost. Verifier kiểm tool/state/source, không tin model nói success.

## 5. Policy Chain + State Machine (UC-09/13)

```python
def authorize_effect(ctx, action, approval, policy_version):
    require_authenticated_principal(ctx)
    require_tenant_scope(ctx, action.resource)
    require_role_and_attributes(ctx, action)
    require_registered_tool(action)
    require_risk_and_budget(ctx, action)
    if action.needs_approval:
        verify_approval_binding(approval, ctx, action, policy_version)
    return Decision.allow()
```

Bất kỳ fail → deny reason + audit. Revalidate khi execute; approval bound workspace/actor/action/resource/version/hash/expiry, replay receipt. Domain methods enforce transitions, không update status tùy ý từ request. Test cross-tenant API/repository/RAG/tool/telemetry; terminal run never returns running.

## 6. Idempotency + Retry + Reconciliation (UC-05/14/15)

```python
key = stable_effect_key(workspace, run, logical_step, action_hash)
claim = effects.atomic_claim_or_read(key)
if claim.verified:
    return claim.result_ref
if claim.unknown:
    return reconcile_or_manual_review(claim)
if not claim.owned_by_current_attempt:
    return wait_or_requeue_bounded()
persist_audit_intent_or_deny()
result = connector.execute_with_idempotency_key_if_supported(key)
return verify_and_record_effect(result)
```

Timeout/uncertain → record unknown (including lost response), reconcile/read-back before retry. Lease expiry không cho phép blind retry nếu effect unknown. External key only if API really supports. Bounded transient retry with backoff+jitter; circuit breaker for measured outage. Compensation separate authorized operation. Test concurrency, duplicate, crash local/external boundary, approval expiry, manual review.

## 7. Workflow Interpreter + immutable version (UC-12–14)

```text
Draft DSL -> strict schema / DAG cycle / type / ref / scope validation
          -> effect-free dry-run -> human approval
          -> immutable published version/hash
          -> trigger receipt pins version
          -> deterministic runner -> typed gateway
```

Restricted operators/typed values; no arbitrary eval/script. Dependencies/skip/timeout/retry/terminal explicit. Edit published workflow creates new draft. Beat wake dispatcher, DB receipt decides logical run. Tests cycle, unknown tool/ref, immutable publish, dry-run zero writes, duplicate event, scope/budget.

## 8. Cross-cutting pipeline (K8 mọi UC)

```text
trusted context -> schema validation -> trace segment
-> policy/budget -> approval when required -> audit intent
-> idempotent tool attempt -> adapter -> outcome/post-condition
-> redacted telemetry -> typed result
```

Không nuốt lỗi nghiệp vụ; append audit mọi attempt kể cả deny, privileged effects fail closed nếu thiếu audit intent. Sanitizer trước sink, fixed event codes, stable span names, safe attrs; no raw credentials/payload/PII. Usage per model attempt, pricing snapshot, unknown separate. Run/trace links theo §6; audit không sample. Span/metric không thay business verification.

## 9. Frontend feature pattern

```typescript
// Illustration only; production API schema covers all canonical run statuses.
type RunSummary = { id: string; status: string };
// UI calls typed API, server decides permissions and valid transitions.
```

- Feature chat/workflows/approvals/runs/admin owns page/components/query keys/hooks; shared UI/API client. TanStack Query for server state, invalidate/refetch on mutation/SSE; Zustand UI state only.
- Server decides auth, publish, workflow validity and cost. Never put ERP/provider secret in frontend. Zod UX validation, Pydantic strict again server-side. Sync client types with OpenAPI when defined.
- Loading/empty/denied/error/retry/partial/paused; accessible text not color alone, SSE reconnect/cursor and scoped fallback. React Flow graph serialized to versioned DSL, validated server-side. Unit and Playwright critical flows, negative auth.

## 10. Clean code & business correctness

- SOLID như tiêu chí: một trách nhiệm, mở rộng tại điểm thay đổi có thật, adapters substitutable, interface hẹp, dependency inversion ở IO. DRY shared invariants, KISS/YAGNI; không ép abstraction/pattern chỉ để đẹp.
- Python snake_case/PascalCase, TS camelCase/PascalCase; clear domain names, stable error codes, typed input/output, no magic numbers, config injection, small cohesive module, no circular imports/dead code/global mutable state. Comment WHY. Một nguồn contract, không copy schema tùy ý.
- Business rule nằm domain/application/policy, không router/UI/prompt/raw SQL rải trong agent. Validate trust boundary, typed safe errors, không silent catch-all. Async IO đúng, long/CPU tasks worker.
- Workspace/resource scoped all queries/writes; server principal, document state, role, quantity/UOM/price validity/currency/effective time/Decimal rounding. Draft ≠ final posting; LLM text ≠ verified effect; clarify thiếu dữ kiện. Không thanh toán thật, ký số, arbitrary shell/SQL/script, bulk delete.
- DB migration/version/rollback plan; unique constraints, transactions, concurrency strategy khi cần. Pagination, bounded payload, avoid N+1; index theo workload đo được. No premature optimization.
- Secrets env/store, no committed sensitive logs/data/tokens; synthetic fixture, least privilege, scoped endpoint allowlist, webhook replay prevention. New dependency có reason, compatibility/license/security review, pin+lock.

## 11. Definition of Done & review checklist

1. Xác định UC/phase/K, F/H/E, common security/observability gates từ đặc tả chi tiết. Docs-only không đánh dấu UC PASS.
2. Smallest coherent change; happy/negative/boundary and replay/concurrency when relevant; mock contract and sandbox parity khi scoped.
3. Targeted lint/type/tests trước, impacted contract/integration/security suite sau; release cần full required regression. Pin fixture/config/model/tool/pricing; deterministic oracle, không LLM judge cho phép tính/quyền/state.
4. Report command actually run, N planned/executed/PASS/FAIL/ERROR/SKIP per UC, observed metrics/evidence, limitations. No PASS thiếu gate.
5. Update affected docs, migration/rollback, trace/audit refs. Architectural change ADR: context, decision, alternatives, consequences, tests; không tự sửa original spec.

- [ ] Đúng nghiệp vụ/owner dữ liệu và dependency direction?
- [ ] Pattern đơn giản nhất, typed contract/scope/action approval đúng boundary?
- [ ] Deterministic computation, no duplicate, reconcile unknown?
- [ ] State run/step/effect rõ, retry/model budget bounded?
- [ ] Log/span/audit sanitized, trace evidence đầy đủ?
- [ ] Negative/regression test, không leak gold/secret?
- [ ] Không thêm dependency/scope vô lý; docs khớp trạng thái thật?

Xem [SYSTEM_ARCHITECTURE.md](SYSTEM_ARCHITECTURE.md) và đặc tả chi tiết §4–8 cho gate đầy đủ.
