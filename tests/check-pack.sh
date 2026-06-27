#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
CONFIG_FILE="${ROOT_DIR}/gitconfig.toml"

fail() {
  echo "not ok - $*" >&2
  exit 1
}

python3 - "$CONFIG_FILE" <<'PY'
import sys
import tomllib

with open(sys.argv[1], 'rb') as handle:
    data = tomllib.load(handle)
assert data['version'] == 1
assert data['aliases']['st'] == 'status --short --branch'
assert 'main' in data['guard']['protected']
assert 'release/*' in data['guard']['protected']
PY

output=$("${ROOT_DIR}/bin/git-alias-pack" --print)
printf '%s\n' "$output" | grep -q '^\[alias\]$' || fail "missing alias section"
printf '%s\n' "$output" | grep -q 'st = status --short --branch' || fail "missing st alias"
"${ROOT_DIR}/bin/git-alias-pack" --check >/dev/null || fail "config check failed"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
git -C "$tmp" init -q
git -C "$tmp" config user.name ci
git -C "$tmp" config user.email ci

echo one > "$tmp/file.txt"
git -C "$tmp" add file.txt
git -C "$tmp" commit -qm one
first=$(git -C "$tmp" rev-parse HEAD)

echo two >> "$tmp/file.txt"
git -C "$tmp" commit -qam two
second=$(git -C "$tmp" rev-parse HEAD)

git -C "$tmp" reset -q --hard "$first"
echo three >> "$tmp/file.txt"
git -C "$tmp" commit -qam three
third=$(git -C "$tmp" rev-parse HEAD)

if printf 'refs/heads/main %s refs/heads/main %s\n' "$third" "$second" | (cd "$tmp" && "${ROOT_DIR}/bin/guard-force-push" origin); then
  fail "force push was allowed"
fi

if ! printf 'refs/heads/main %s refs/heads/main %s\n' "$second" "$first" | (cd "$tmp" && "${ROOT_DIR}/bin/guard-force-push" origin); then
  fail "fast-forward was blocked"
fi

echo "ok - alias pack and guard"
