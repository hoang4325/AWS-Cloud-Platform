#!/usr/bin/env bash
set -euo pipefail

TARGET_URL="${1:?Thieu URL kiem thu (vi du: http://13.212.211.29/api/health)}"
RELEASE_NAME="${2:-cloud-platform-app}"
MAX_RETRIES=5
SLEEP_SEC=5

echo "[Smoke Test] Dang kiem tra $TARGET_URL ..."

for i in $(seq 1 "$MAX_RETRIES"); do
  HTTP_CODE=$(curl -s -o /tmp/health.out -w "%{http_code}" --max-time 5 "$TARGET_URL" || true)
  if [ "$HTTP_CODE" -eq 200 ]; then
    echo "[PASS] Lan thu $i thanh cong (HTTP 200): $(cat /tmp/health.out)"
    exit 0
  fi
  echo "[WARN] Lan thu $i tra ve HTTP $HTTP_CODE. Cho ${SLEEP_SEC}s..."
  sleep "$SLEEP_SEC"
done

echo "[FAIL] Smoke test that bai sau $MAX_RETRIES lan thu! Dang kich hoat Helm Rollback..."
helm rollback "$RELEASE_NAME" 0 --wait
echo "[ROLLBACK COMPLETE] He thong da quay ve phien ban on dinh truoc do."
exit 1
