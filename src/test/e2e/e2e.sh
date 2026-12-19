#!/usr/bin/env bash

set -euo pipefail

BASE_URL="${1:-http://localhost:8080}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/../../.." && pwd)"

EXPECTED_DIR="$SCRIPT_DIR/expected"
REPORT_DIR="$PROJECT_DIR/target/e2e-results"

mkdir -p "$REPORT_DIR"

PASSED=0

fail() {
    echo "[FAIL] $1"
    exit 1
}

check_response() {
    local method="$1"
    local endpoint="$2"
    local expected_status="$3"
    local test_name="$4"
    local expected_file="${5:-}"

    local response_file="$REPORT_DIR/$test_name.txt"
    local status

    status=$(curl --silent --show-error \
        --max-time 10 \
        -X "$method" \
        -o "$response_file" \
        -w "%{http_code}" \
        "$BASE_URL$endpoint") || fail "$test_name: request failed"

    if [[ "$status" != "$expected_status" ]]; then
        fail "$test_name: expected HTTP $expected_status, got $status"
    fi

    if [[ -n "$expected_file" ]]; then
        local expected
        local actual

        expected=$(tr -d '\r' < "$expected_file")
        actual=$(tr -d '\r' < "$response_file")

        if [[ "$expected" != "$actual" ]]; then
            echo "Expected:"
            printf '%s\n' "$expected"
            echo "Actual:"
            printf '%s\n' "$actual"
            fail "$test_name: response body mismatch"
        fi
    fi

    echo "[PASS] $test_name (HTTP $status)"
    PASSED=$((PASSED + 1))
}

echo "=================================="
echo "JFiglet E2E tests"
echo "Target: $BASE_URL"
echo "=================================="

READY=false

for ((i=0; i<30; i++)); do
    if curl -fsS --max-time 2 \
        "$BASE_URL/health" > /dev/null 2>&1; then
        READY=true
        break
    fi

    sleep 1
done

[[ "$READY" == "true" ]] || fail "Application is unavailable"

# Test 1: Health check
check_response GET "/health" 200 "health"

[[ "$(tr -d '\r' < "$REPORT_DIR/health.txt")" == "OK" ]] \
    || fail "Unexpected health response"

# Test 2: Generate HELLO banner
check_response GET "/figlet?text=HELLO" 200 \
    "generate-hello" "$EXPECTED_DIR/hello.txt"

# Test 3: Generate Hello World banner
check_response GET "/figlet?text=Hello%20World" 200 \
    "generate-hello-world" "$EXPECTED_DIR/hello-world.txt"

# Test 4: Empty text
check_response GET "/figlet?text=" 400 "empty-text"

# Test 5: Missing parameter
check_response GET "/figlet" 400 "missing-parameter"

# Test 6: Unknown endpoint
check_response GET "/unknown" 404 "unknown-endpoint"

# Test 7: Unsupported HTTP method
check_response POST "/figlet" 405 "invalid-method"

echo "=================================="
echo "E2E tests passed: $PASSED/7"
echo "ALL E2E TESTS PASSED"
echo "=================================="