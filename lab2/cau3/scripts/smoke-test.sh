#!/usr/bin/env bash
# Kiểm tra ứng dụng sau khi chạy (Docker Compose hoặc Kubernetes) qua order-service.
# Cách dùng: bash scripts/smoke-test.sh <ORDER_URL> [EXPECTED_VERSION]
#   ORDER_URL        ví dụ http://localhost:3002 hoặc http://<EC2>:30080
#   EXPECTED_VERSION nếu có, /health phải trả đúng phiên bản này (dùng sau deploy).
set -euo pipefail

ORDER_URL="${1:?Thiếu ORDER_URL, ví dụ http://localhost:3002}"
EXPECTED_VERSION="${2:-}"
RETRIES="${SMOKE_RETRIES:-10}"
FAILED=0
BODY_FILE="$(mktemp)"
trap 'rm -f "$BODY_FILE"' EXIT

pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1"; FAILED=1; }

# Gọi API: in ra mã HTTP, nội dung phản hồi ghi vào $BODY_FILE
call() {
  local method="$1" path="$2" data="${3:-}"
  if [[ -n "$data" ]]; then
    curl -sS -m 5 -o "$BODY_FILE" -w '%{http_code}' -X "$method" \
      -H 'content-type: application/json' -d "$data" "${ORDER_URL}${path}"
  else
    curl -sS -m 5 -o "$BODY_FILE" -w '%{http_code}' -X "$method" "${ORDER_URL}${path}"
  fi
}

# 1. Chờ order-service sẵn sàng
for ((i = 1; i <= RETRIES; i++)); do
  if code=$(call GET /health 2>/dev/null) && [[ "$code" == "200" ]]; then
    break
  fi
  echo "Chờ order-service ($i/$RETRIES)..."
  sleep 3
done
health=$(cat "$BODY_FILE" 2>/dev/null || true)
if [[ "${code:-}" == "200" ]]; then pass "GET /health -> 200 $health"; else fail "GET /health không phản hồi 200"; fi

# 2. Đúng phiên bản vừa deploy
if [[ -n "$EXPECTED_VERSION" ]]; then
  if grep -q "\"version\":\"${EXPECTED_VERSION}\"" <<<"$health"; then
    pass "phiên bản đang chạy là ${EXPECTED_VERSION}"
  else
    fail "phiên bản mong đợi ${EXPECTED_VERSION}, nhận được: $health"
  fi
fi

# 3. Giao tiếp order-service -> product-service: tạo đơn hàng hợp lệ
code=$(call POST /orders '{"productId":"p1","quantity":2}' || true)
body=$(cat "$BODY_FILE" 2>/dev/null || true)
if [[ "$code" == "201" ]] && grep -q '"total":1700000' <<<"$body"; then
  pass "POST /orders p1 x2 -> 201 $body"
else
  fail "POST /orders p1 x2 -> $code $body"
fi

# 4. Sản phẩm không tồn tại phải trả 404 (product-service trả lời đúng)
code=$(call POST /orders '{"productId":"khong-co","quantity":1}' || true)
if [[ "$code" == "404" ]]; then pass "POST /orders sản phẩm không tồn tại -> 404"; else fail "sản phẩm không tồn tại -> $code"; fi

if [[ "$FAILED" -ne 0 ]]; then
  echo "SMOKE TEST: THẤT BẠI"
  exit 1
fi
echo "SMOKE TEST: THÀNH CÔNG"
