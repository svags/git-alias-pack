#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
CONFIG_FILE="${ROOT_DIR}/gitconfig.toml"

python3 - "$CONFIG_FILE" <<'PY'
import sys
import tomllib

with open(sys.argv[1], 'rb') as handle:
    data = tomllib.load(handle)
assert 'release/*' in data['guard']['protected']
PY

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
git -C "$tmp" init -q
git -C "$tmp" config user.name ci
git -C "$tmp" config user.email ci
echo base > "$tmp/file.txt"
git -C "$tmp" add file.txt
git -C "$tmp" commit -qm base
base=$(git -C "$tmp" rev-parse HEAD)
echo remote >> "$tmp/file.txt"
git -C "$tmp" commit -qam remote
remote=$(git -C "$tmp" rev-parse HEAD)
git -C "$tmp" reset -q --hard "$base"
echo local >> "$tmp/file.txt"
git -C "$tmp" commit -qam local
local=$(git -C "$tmp" rev-parse HEAD)

if printf 'refs/heads/release/1.0 %s refs/heads/release/1.0 %s\n' "$local" "$remote" | (cd "$tmp" && "${ROOT_DIR}/bin/guard-force-push" origin); then
  echo "not ok - release force push was allowed" >&2
  exit 1
fi

echo "ok - release pattern is protected"
