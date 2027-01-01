# CI/CD Lab — GitHub Actions + Jenkins

## 1. Mục tiêu và phạm vi

P0 training: học giao diện, jobs/stages, artifacts, container registry, CI/CD, agent, manual input và rollback. Không có backend/frontend thực thi; image chỉ phục vụ một trang tĩnh và health endpoint. Không có UC/harness/eval/security gate sản phẩm được nghiệm thu bởi lab. Dockerfile app, release security scanning, full eval và production deployment bổ sung theo UC/phase thật.

```mermaid
flowchart LR
    F[infra/ci-cd-foundation] --> PR[PR to dev]
    PR --> CI[GitHub Actions validate + build + smoke]
    CI --> DEV[Review / merge dev]
    DEV --> P[Publish exact tested image to GHCR]
    P --> A[Digest + commit artifact]
    A --> J[Jenkins trusted job - manual parameters]
    J --> S[Pull / Preflight / Human approval]
    S --> D[Local staging :18080]
    D --> R[Smoke / rollback on failure]
```

## 2. Branch strategy

- `master`: stable release; merge `dev` through PR, not direct push.
- `dev`: integration branch, hiện là base làm việc.
- `infra/ci-cd-foundation`: branch ngắn hạn cho lab này; PR về `dev`.
- `feat/ucXX-*`, `fix/*`, `docs/*`, `test/*`: branch từ `dev` khi cần; không cần tạo sẵn.

Nếu file mới đang nằm uncommitted trên `dev`, chạy trong PowerShell:

```powershell
git status
git switch -c infra/ci-cd-foundation
git status
```

Lệnh này giữ các file chưa commit trong working tree. Nếu branch đã tồn tại, kiểm tra tình trạng trước khi dùng `git switch infra/ci-cd-foundation`. Không reset/force push. Sau review, stage đúng files và commit:

```powershell
git add .github .gitignore .gitattributes Jenkinsfile infrastructure/ci infrastructure/jenkins docs/guide/CI_CD_LAB.md README.md
git diff --cached --stat
git commit -m "ci: add GitHub Actions and Jenkins training foundation"
git push -u origin infra/ci-cd-foundation
```

GitHub → Pull requests → New pull request: base `dev`, compare `infra/ci-cd-foundation`. Xem Checks trước merge. PR/issue templates thường được GitHub lấy từ default branch; nếu chưa xuất hiện khi còn ở topic/dev, chúng sẽ có sau khi merge vào default `master`. Có thể manually copy template từ branch trong lúc học. Thiết lập branch rules cho `dev`/`master`, yêu cầu PR và status `Validate and smoke-test training image` sau khi check xuất hiện; không yêu cầu publish job đối với PR vì job đó phải skip.

## 3. GitHub Actions UI

File `.github/workflows/ci.yml`: push tất cả nhánh, PR target dev/master, workflow_dispatch. Topic/PR build và smoke test, không publish. Push hoặc manual run trên dev/master sau CI success mới có job publish; default branch phải có workflow để nút Run workflow hiện đầy đủ.

1. Actions → **Foundation CI and training image** → chọn một run.
2. Chọn job **Validate and smoke-test training image**. Mở từng step: checkout, validation, Bash syntax, Docker build, smoke. Xem log và exit code; sửa lỗi trên topic branch, không disable checks.
3. Merge PR vào dev; mở run mới trên dev. Job publish nhận đúng image tar đã test từ job trước (không rebuild). Job này có packages:write; PR job chỉ contents:read.
4. Summary và Artifacts → `jenkins-release` → `jenkins-release.txt`: lưu `IMAGE_DIGEST` và `SOURCE_COMMIT` cùng run. GHCR package `ai-business-automation-platform-training`, tag commit SHA, deploy theo immutable digest, không dùng latest.
5. Repo → Packages (hoặc profile Packages) → package → settings: nếu cần, cấp workflow repo package access. GHCR package có thể private mặc định. Chỉ đổi public nếu chủ repo muốn công khai training fixture; hoặc dùng read-only credential như §5.

Release digest lấy từ push output, pull lại theo digest và đối chiếu revision. OCI source/revision labels + digest không phải signed attestation. Lab dùng manual trusted release selection; không tuyên bố provenance cryptographic, security scan hoặc automatic CI API attestation verification.

## 4. Jenkins local setup — Controller

Prerequisites: Windows Docker Desktop đang chạy Linux containers, Git, repo đã push. Chỉ hướng dẫn, không tự start service. Controller dùng Docker named volume, bind localhost:8081 để tránh ERPNext:8080. Không expose ra Internet.

Từ repo root:

```powershell
docker compose -f infrastructure/jenkins/compose.yml up -d controller
docker compose -f infrastructure/jenkins/compose.yml ps
docker compose -f infrastructure/jenkins/compose.yml exec controller cat /var/jenkins_home/secrets/initialAdminPassword
```

Mở http://localhost:8081 → unlock Jenkins bằng password hiển thị local → Install suggested plugins → tạo admin cá nhân. Không paste password vào GitHub/chat/screenshot. Kiểm tra plugins Pipeline, Git, Credentials Binding và Pipeline Input Step; cài qua UI nếu thiếu. Không bật anonymous access; Manage Jenkins → Nodes → Built-In Node → Configure → Number of executors = 0. Controller không chạy job/deploy và không mount Docker socket.

## 5. Jenkins Agent và Credentials

**Rủi ro:** agent profile `trusted-agent` mount `/var/run/docker.sock`, chạy user root trong agent để thực hành Docker Desktop Linux containers. Docker socket có quyền mạnh tương đương quản trị Docker host/VM; không chạy code PR công khai, không mount secret host, không dùng trên production. Chỉ bật khi chấp nhận rủi ro local; ưu tiên Docker daemon/VM chuyên dành lab hoặc agent tách biệt nếu cần bảo mật cao hơn. Nếu không chấp nhận, dừng ở controller UI, chưa chạy deploy lab.

1. Manage Jenkins → Nodes → New Node → tên `docker-lab`, Permanent Agent.
2. Remote root `/home/jenkins/agent`, executors `1`, label `docker-lab`, Usage: Only build jobs with label expressions matching node, Launch method: Launch agents by connecting it to the controller. Save. Copy node secret hiển thị trong agent instructions (không copy password controller).
3. Tạo file `.env` local bên cạnh compose (đã gitignore):

```powershell
Copy-Item infrastructure/jenkins/.env.example infrastructure/jenkins/.env
notepad infrastructure/jenkins/.env
```

Điền `JENKINS_AGENT_SECRET` bằng secret từ UI, lưu. Sau đó:

```powershell
docker compose -f infrastructure/jenkins/compose.yml --env-file infrastructure/jenkins/.env --profile trusted-agent up -d --build agent
```

Kiểm tra node Online. Nếu lỗi: xem log agent trong terminal của bạn, không công khai secret, kiểm tra name, WebSocket, Docker engine ở Linux mode. Không bỏ authentication/permission để sửa lỗi.

GHCR public fixture: không cần credential. GHCR private: tạo PAT classic chỉ `read:packages` theo quyền repo/package; Jenkins → Manage Jenkins → Credentials → (global hoặc folder riêng) → Add Credentials → Username with password, username GitHub, password PAT, ID `ghcr-read`. Không dùng write/delete PAT. Job checkbox PRIVATE_PACKAGE mới sử dụng credential, Docker config tạm và logout sau pull. Token giữ trong Jenkins, không trong Git. Nếu clone private repo cần thêm SCM read credential riêng; repo public không cần.

## 6. Tạo Jenkins Pipeline (UI)

1. New Item → `ai-platform-training-cd` → Pipeline → OK.
2. Pipeline → Definition: Pipeline script from SCM → SCM Git.
3. Repository URL `https://github.com/giaphu39/AI-Business-Automation-Platform.git`, branch specifier `*/dev`, Script Path `Jenkinsfile`. Chỉ dev đã review hoặc master; không cấu hình Multibranch tự chạy fork PR trên trusted-agent. Lab không cần webhook công khai.
4. Save. Lần đầu Build Now có thể khởi tạo parameters và fail do digest trống (intentional validation). Sau đó Build with Parameters; paste `IMAGE_DIGEST`, `SOURCE_COMMIT` từ cùng successful CI artifact; đánh PRIVATE_PACKAGE nếu cần. Không truyền URL/image tùy ý.
5. Quan sát stage graph (Pipeline Stage View nếu plugin có), console log và artifacts:
   - Checkout trusted scripts.
   - Validate release / Pull: fixed GHCR repo, digest format, label revision/source check.
   - Preflight smoke: disposable container no published port, strict health check.
   - Manual staging approval: chọn Deploy training fixture nếu đúng release; nếu Abort/timeout thì staging không bị thay đổi.
   - Deploy / smoke / rollback: replace owned lab container; bind localhost:18080; health fail thì cố khôi phục prior container. Job vẫn fail khi rollback thành công.
6. Mở http://localhost:18080 và `/healthz` trong trình duyệt local để kiểm tra host port. Pipeline smoke thực hiện bên trong container, không claim đã kiểm thử host routing từ Jenkins.

Pipeline lưu `lab-release-evidence.txt` trong build artifacts. Chỉ state P0 training. Rollback khi mất Docker daemon/agent hoặc bị kill cứng có thể không chạy trap; kiểm tra staging/backup trước retry. Không dùng production/business rollback cho lab này.

## 7. Bài thực hành

| Bài | Thao tác | Expected |
|---|---|---|
| CI pass | PR valid topic→dev | Check xanh, publish skip |
| CI fail | Trong topic thử đổi fixture health contract sai, sau đó revert | Validation/smoke đỏ; không publish |
| Release | Merge dev; lấy digest/commit | GHCR publish artifact |
| Invalid digest | Jenkins build params sai | Validate fail, không deploy |
| Pause/abort | Abort approval | Không tác động staging |
| Deploy | Approve đúng artifact | Staging localhost:18080, internal smoke pass |
| New release | Thay text training HTML qua PR, merge, build tiếp | Digest khác, thay phiên bản |
| Manual rollback | Chạy lại digest + commit cũ từ successful run | Pull/publish staging phiên bản cũ, qua approval |

Để nghiên cứu automatic rollback fault lab: chỉ khi staging hiện chạy và đã lưu digest cũ, chủ động tạo fault scenario trong môi trường disposable, không đổi health gate thành pass giả. Không chạy lỗi cố ý trên môi trường nghiệp vụ. Quan sát failure console/backup restore; hard abort có thể cần recovery thủ công. Ghi expected/actual trước kết luận.

## 8. Kiểm tra và dừng lab

```powershell
python infrastructure/ci/validate_foundation.py
docker compose -f infrastructure/jenkins/compose.yml --profile trusted-agent config --quiet
docker ps --filter 'label=com.ai-platform.training=true'
docker compose -f infrastructure/jenkins/compose.yml --profile trusted-agent stop
```

Stop Compose dừng Jenkins nhưng staging container tạo qua agent vẫn có thể chạy. Nếu muốn dừng fixture, kiểm tra đúng label/name trước: `docker stop ai-platform-lab-staging`. Không `docker system prune`, không `down -v` nếu muốn giữ Jenkins configuration/history. Resume controller bằng lệnh up, agent cần `.env` và profile.

## 9. Giới hạn thiết kế và mở rộng

- Image base và action major tags là lab defaults, chưa pin digest/SHA; trước release thật pin verified digest/commit, scan CVE, SBOM/provenance, review dependencies. Docker image này chỉ static fixture.
- Jenkins script cố định GHCR repository theo repo của Phú; khi fork/đổi tên phải review repo/source allowlist, không chuyển thành arbitrary image param.
- Không có automatic deploy production, signed release verification, application tests/eval, K8s manifests hay external cloud provisioning. P1/P2 thêm pipeline stages đúng F/H/E và gate theo [SYSTEM_ARCHITECTURE.md](../design/SYSTEM_ARCHITECTURE.md). Giữ nguyên đặc tả hệ thống, không gọi demo app là MVP.
- Official reference: https://docs.github.com/en/actions, https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-container-registry, https://www.jenkins.io/doc/book/pipeline/syntax/, https://www.jenkins.io/doc/book/using/using-agents/.
