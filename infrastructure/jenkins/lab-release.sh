#!/usr/bin/env bash
# Trusted local training deployment only; no arbitrary image, host or command parameter.
set -Eeuo pipefail
repo=ghcr.io/giaphu39/ai-business-automation-platform-training
source_url=https://github.com/giaphu39/ai-business-automation-platform
stage=ai-platform-lab-staging
backup=ai-platform-lab-backup
preflight=ai-platform-lab-preflight
owner_label=com.ai-platform.training
mode=${1:-}
digest=${RELEASE_DIGEST:-}
commit=${RELEASE_COMMIT:-}
[[ "$digest" =~ ^sha256:[a-f0-9]{64}$ && "$commit" =~ ^[a-f0-9]{40}$ ]] || { echo 'Invalid digest or commit'; exit 2; }
image="$repo@$digest"

exists() { docker container inspect "$1" >/dev/null 2>&1; }
owned() { [[ $(docker container inspect --format '{{index .Config.Labels "com.ai-platform.training"}}' "$1") == 'true' ]]; }
require_owned() { owned "$1" || { echo "Refusing to alter unrelated container: $1" >&2; return 1; }; }

verify_image() {
  local revision origin
  revision=$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.revision"}}' "$image")
  origin=$(docker image inspect --format '{{index .Config.Labels "org.opencontainers.image.source"}}' "$image")
  [[ "$revision" == "$commit" && "${origin,,}" == "$source_url" ]] || { echo 'Image source/revision label mismatch'; return 1; }
}

smoke() {
  local name=$1
  for attempt in {1..20}; do
    if docker exec "$name" python -c 'import json, urllib.request; r=urllib.request.urlopen("http://127.0.0.1:8080/healthz", timeout=2); assert json.load(r) == {"status":"ok","scope":"ci-cd-training-fixture"}' >/dev/null 2>&1; then
      echo "Smoke passed: $name"
      return 0
    fi
    sleep 1
  done
  echo "Smoke failed: $name" >&2
  return 1
}

run_fixture() {
  local name=$1; shift
  docker run -d --name "$name" --label "$owner_label=true" --read-only \
    --cap-drop ALL --security-opt no-new-privileges --pids-limit 64 \
    --memory 128m --cpus 0.5 "$@" "$image"
}

case "$mode" in
  pull)
    docker info >/dev/null
    # Use an isolated config; no registry credential persisted on the agent.
    export DOCKER_CONFIG
    DOCKER_CONFIG=$(mktemp -d)
    trap 'docker logout ghcr.io >/dev/null 2>&1 || true; rm -f "$DOCKER_CONFIG/config.json"; rmdir "$DOCKER_CONFIG" 2>/dev/null || true' EXIT
    if [[ -n ${GHCR_TOKEN:-} ]]; then
      printf '%s' "$GHCR_TOKEN" | docker login ghcr.io -u "${GHCR_USER:?Missing GHCR username}" --password-stdin
    fi
    docker pull "$image"
    verify_image
    printf 'IMAGE_REF=%s\nSOURCE_COMMIT=%s\n' "$image" "$commit" > lab-release-evidence.txt
    ;;
  preflight)
    verify_image
    if exists "$preflight"; then echo 'Preflight container already exists; inspect manually.'; exit 1; fi
    trap 'if exists "$preflight" && owned "$preflight"; then docker rm -f "$preflight" >/dev/null || true; fi' EXIT
    run_fixture "$preflight"
    smoke "$preflight"
    ;;
  deploy)
    verify_image
    if exists "$backup"; then echo 'Backup name already exists; inspect the previous release manually.'; exit 1; fi
    if exists "$stage"; then require_owned "$stage"; fi

    # On unsuccessful replacement, restore the prior local container when possible.
    # A first deployment has no backup; remove only the owned failed candidate.
    old_moved=0
    candidate_attempted=0
    rollback() {
      local code=$?
      trap - EXIT
      if (( code != 0 )); then
        set +e
        if (( candidate_attempted )) && exists "$stage" && owned "$stage"; then docker rm -f "$stage"; fi
        if (( old_moved )) && exists "$backup" && owned "$backup"; then
          if docker rename "$backup" "$stage" && docker start "$stage" && smoke "$stage"; then
            echo 'Rollback restored previous training container.'
          else
            echo 'Automatic rollback incomplete; inspect staging/backup manually.' >&2
          fi
        fi
        echo 'DEPLOYMENT=FAILED (rollback attempted if prior container existed)' >> lab-release-evidence.txt
      fi
      exit "$code"
    }
    trap rollback EXIT
    if exists "$stage"; then
      docker rename "$stage" "$backup"
      old_moved=1
      docker stop "$backup"
    fi
    candidate_attempted=1
    run_fixture "$stage" --restart unless-stopped -p 127.0.0.1:18080:8080
    smoke "$stage"
    if (( old_moved )); then require_owned "$backup"; docker rm "$backup"; fi
    trap - EXIT
    echo 'DEPLOYMENT=PASSED_INTERNAL_SMOKE' >> lab-release-evidence.txt
    echo 'Verify published host port manually at http://localhost:18080.'
    ;;
  *) echo 'Usage: lab-release.sh pull | preflight | deploy'; exit 2 ;;
esac
