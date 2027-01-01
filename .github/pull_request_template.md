## Mục tiêu / Summary

<!-- Vấn đề, thay đổi và lý do -->
Closes #

## Phạm vi

- Phase / UC ID / Harness K: <!-- hoặc P0 infra/docs -->
- Target branch: `dev` (feature/infra), `master` (release từ dev)
- Scope không thực hiện:

## Thiết kế & ảnh hưởng

- Contract/pattern, data ownership, migration/rollback (nếu có):
- Security/approval/tenant isolation/telemetry impact:
- Chi phí LLM/hạ tầng và dependencies mới (nếu có):

## Kiểm thử / Evidence

| Test / Gate | Lệnh hoặc evidence | Kết quả thật |
|---|---|---|
| Lint/type/unit | | |
| Contract/integration/security | | |
| F/H/E evaluation (nếu là UC) | | |
| Trace/audit / CI/CD training | | |

## Checklist

- [ ] Đã đọc đặc tả và thiết kế liên quan.
- [ ] Scope phù hợp, không có refactor ngoài yêu cầu.
- [ ] Negative tests/effect recovery được kiểm tra nếu có ảnh hưởng.
- [ ] Không lộ secrets, PII, raw telemetry hay eval gold.
- [ ] Docs, contracts và limitation cập nhật đúng trạng thái.
- [ ] Gate chưa chạy được ghi rõ, không tuyên bố PASS giả.

## Screenshots / Logs (scrubbed) / Known limitations

<!-- Không dán raw token, credential, dữ liệu khách hàng hoặc gold. -->
