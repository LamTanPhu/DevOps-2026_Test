#!/usr/bin/env bash
# End-to-end check of a RUNNING stack: app -> API -> MongoDB, Prometheus targets, Grafana dashboard.
#   ./scripts/smoke-test.sh                       # local stack (docker compose up -d)
#   APP_URL=http://203.0.113.10 PROM_URL= GRAFANA_URL=http://203.0.113.10:3001 ./scripts/smoke-test.sh   # the VPS
# Set PROM_URL to an empty value to skip the Prometheus check (it is not public on the VPS).
set -euo pipefail

APP_URL="${APP_URL:-http://localhost:3000}"
PROM_URL="${PROM_URL-http://localhost:9090}"
GRAFANA_URL="${GRAFANA_URL:-http://localhost:3001}"
GRAFANA_USER="${GRAFANA_USER:-admin}"
GRAFANA_PASSWORD="${GRAFANA_PASSWORD:-admin}"

pass() { echo "  PASS  $*"; }
fail() { echo "  FAIL  $*" >&2; exit 1; }
retry_curl() { curl -fsS --retry 12 --retry-delay 5 --retry-connrefused --retry-all-errors "$@"; }

echo "1) API health (nginx -> backend -> MongoDB)"
retry_curl "$APP_URL/api/health" | grep -q '"status":"ok"' && pass "$APP_URL/api/health is ok" || fail "health check"

echo "2) Real user flow: register -> add task -> list tasks -> delete task"
EMAIL="smoke$(date +%s)$RANDOM@example.com"
REG=$(curl -fsS -X POST "$APP_URL/api/user/register" -H 'Content-Type: application/json' \
  -d "{\"name\":\"Smoke Test\",\"email\":\"$EMAIL\",\"password\":\"Sm0ke-Test-Pass!\"}") || fail "register"
TOKEN=$(echo "$REG" | sed -E 's/.*"token":"([^"]+)".*/\1/')
[ -n "$TOKEN" ] && [ "$TOKEN" != "$REG" ] || fail "no token in register response: $REG"
pass "registered $EMAIL"

ADD=$(curl -fsS -X POST "$APP_URL/api/task/addTask" -H 'Content-Type: application/json' \
  -H "Authorization: Bearer $TOKEN" -d '{"title":"smoke task","description":"created by smoke-test.sh"}') || fail "addTask"
TASK_ID=$(echo "$ADD" | sed -E 's/.*"_id":"([a-f0-9]{24})".*/\1/')
[ ${#TASK_ID} -eq 24 ] || fail "no task id in response: $ADD"
pass "task created ($TASK_ID)"

curl -fsS "$APP_URL/api/task/getTask" -H "Authorization: Bearer $TOKEN" | grep -q "smoke task" \
  && pass "task is listed (data really stored in MongoDB)" || fail "task not listed"
curl -fsS -X DELETE "$APP_URL/api/task/$TASK_ID" -H "Authorization: Bearer $TOKEN" >/dev/null && pass "task deleted" || fail "delete"

if [ -n "$PROM_URL" ]; then
  echo "3) Prometheus: every scrape target must be up"
  OK=0
  for _ in $(seq 1 18); do
    RES=$(curl -fsS "$PROM_URL/api/v1/query?query=up" || true)
    UP=$(echo "$RES" | grep -o '"1"\]' | wc -l || true)
    DOWN=$(echo "$RES" | grep -o '"0"\]' | wc -l || true)
    if [ "$UP" -ge 3 ] && [ "$DOWN" -eq 0 ]; then OK=1; break; fi
    sleep 5
  done
  [ "$OK" -eq 1 ] && pass "$UP targets up (prometheus, node, mongodb), 0 down" || fail "targets: up=$UP down=$DOWN  -> $RES"
fi

echo "4) Grafana: healthy and the dashboard is provisioned"
retry_curl "$GRAFANA_URL/api/health" | grep -q '"database": *"ok"' && pass "Grafana is healthy" || fail "grafana health"
curl -fsS -u "$GRAFANA_USER:$GRAFANA_PASSWORD" "$GRAFANA_URL/api/search?query=Todo" | grep -q "Hardware" \
  && pass "dashboard 'Todo App - Hardware & MongoDB' is provisioned" || fail "dashboard not found (wrong Grafana password?)"

echo; echo "ALL CHECKS PASSED"
