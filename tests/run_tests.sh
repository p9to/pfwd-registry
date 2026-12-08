#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

export PFWD_CONFIG="$TMP/pfwd.toml"
export PFWD_REGISTRY="$TMP/registry.json"
cat > "$PFWD_CONFIG" <<'TOML'
registry = "ignored-by-env"
default_host = "127.0.0.1"
default_proto = "tcp"
TOML

fail() {
  printf 'test failure: %s\n' "$*" >&2
  exit 1
}

"$ROOT/bin/pfwd" init >/dev/null
"$ROOT/bin/pfwd" add api 8080 --note 'primary api' >/dev/null
"$ROOT/bin/pfwd" add metrics 9090 --host 0.0.0.0 >/dev/null
"$ROOT/bin/pfwd" add cache 6379 >/dev/null
"$ROOT/bin/pfwd" add cache-alt 6379 --host 0.0.0.0 >/dev/null

if "$ROOT/bin/pfwd" add api 8081 >/dev/null 2>&1; then
  fail 'duplicate name accepted'
fi
if "$ROOT/bin/pfwd" add web 8080 >/dev/null 2>&1; then
  fail 'port conflict accepted'
fi
"$ROOT/bin/pfwd" add web 8080 --host 0.0.0.0 >/dev/null

if "$ROOT/bin/pfwd" check 6379 --host 127.0.0.1 >/dev/null 2>&1; then
  fail 'host conflict not detected'
fi
"$ROOT/bin/pfwd" check 6379 --host 127.0.0.2 >/dev/null

out="$("$ROOT/bin/pfwd" list)"
printf '%s\n' "$out" | grep -q 'api' || fail 'api missing from list'
printf '%s\n' "$out" | grep -q 'metrics' || fail 'metrics missing from list'

if "$ROOT/bin/pfwd" check 8080 >/dev/null 2>&1; then
  fail 'check accepted a conflict'
fi
available="$("$ROOT/bin/pfwd" check 8080 --host 127.0.0.1 --proto udp)"
printf '%s\n' "$available" | grep -q 'available' || fail 'udp check failed'

show="$("$ROOT/bin/pfwd" show api)"
printf '%s\n' "$show" | grep -q '8080' || fail 'show omitted port'

"$ROOT/bin/pfwd" remove api >/dev/null
if "$ROOT/bin/pfwd" show api >/dev/null 2>&1; then
  fail 'removed entry still visible'
fi

python3 - "$PFWD_REGISTRY" <<'PY'
import json
import sys
with open(sys.argv[1], encoding='utf-8') as handle:
    data = json.load(handle)
names = sorted(entry['name'] for entry in data['forwards'])
assert names == ['cache', 'cache-alt', 'metrics', 'web'], names
PY

printf 'all tests passed\n'
