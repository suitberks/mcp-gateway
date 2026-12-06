#!/bin/sh
# Builds the gateway image and checks every route and client against a stand-in upstream.
set -u
cd "$(dirname "$0")/.."

network=mcp-gateway-test
image=mcp-gateway-test
gateway=http://127.0.0.1:18080
upstream='"path": "/mcp", "host": "telegram-mcp-0fezvp:8765", "auth": "Bearer upstream-tok"'
failures=0

cleanup() {
	docker rm -f mcp-gateway-test telegram-mcp-0fezvp >/dev/null 2>&1
	docker network rm "$network" >/dev/null 2>&1
}
trap cleanup EXIT

docker build -q -t "$image" . >/dev/null
docker network create "$network" >/dev/null
docker run -d --name telegram-mcp-0fezvp --network "$network" -v "$PWD/tests/echo.py:/echo.py:ro" python:3.13-alpine python /echo.py >/dev/null
docker run -d --name mcp-gateway-test --network "$network" -p 127.0.0.1:18080:8080 --env-file tests/test.env "$image" >/dev/null
sleep 3

# check <scenario> <expected status> <expected body fragment or -> <curl args...>
check() {
	scenario=$1 status=$2 fragment=$3
	shift 3
	response=$(curl -s -w '\n%{http_code}' -X POST "$@")
	code=$(printf '%s' "$response" | tail -n 1)
	body=$(printf '%s' "$response" | sed '$d')
	if [ "$code" = "$status" ] && { [ "$fragment" = "-" ] || printf '%s' "$body" | grep -qF "$fragment"; }; then
		echo "ok   $scenario"
	else
		echo "FAIL $scenario: got $code $body"
		failures=$((failures + 1))
	fi
}

check "claude token reaches upstream" 200 "$upstream" -H "Authorization: Bearer tok-claude" "$gateway/telegram-andrew-peptides/mcp"
check "codex token reaches upstream" 200 "$upstream" -H "Authorization: Bearer tok-codex" "$gateway/telegram-andrew-peptides/mcp"
check "agy token reaches upstream" 200 "$upstream" -H "Authorization: Bearer tok-agy" "$gateway/telegram-andrew-peptides/mcp"
check "chatgpt secret path reaches upstream" 200 "$upstream" "$gateway/telegram-andrew-peptides/sec123/mcp"
check "wrong token is hidden" 404 - -H "Authorization: Bearer nope" "$gateway/telegram-andrew-peptides/mcp"
check "upstream token is not a client token" 404 - -H "Authorization: Bearer upstream-tok" "$gateway/telegram-andrew-peptides/mcp"
check "empty bearer is hidden" 404 - -H "Authorization: Bearer " "$gateway/telegram-andrew-peptides/mcp"
check "missing token is hidden" 404 - "$gateway/telegram-andrew-peptides/mcp"
check "wrong secret path is hidden" 404 - "$gateway/telegram-andrew-peptides/sec999/mcp"
check "unknown source is hidden" 404 - -H "Authorization: Bearer tok-claude" "$gateway/other/mcp"
check "root is hidden" 404 - "$gateway/"

# An empty variable must stop the container before it serves anything
if docker run --rm --env-file tests/test.env -e MCP_GATEWAY_AGY_TOKEN= "$image" 2>&1 | grep -q "MCP_GATEWAY_AGY_TOKEN is empty"; then
	echo "ok   empty token refuses to start"
else
	echo "FAIL empty token refuses to start"
	failures=$((failures + 1))
fi

[ "$failures" -eq 0 ] && echo "all routes ok" || { echo "$failures failure(s)"; exit 1; }
