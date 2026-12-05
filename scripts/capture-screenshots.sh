#!/usr/bin/env bash
# Stages demo queue runs in a throwaway "demo-shop" repo and captures listing screenshots with `orca plugin shot`.
# Run on a desktop Orca (not `orca serve`) with this folder loaded: `orca plugin dev load . --approve <fingerprint>`.
# Minimize the Orca window first: --theme and --act only apply while it is hidden.
# The script adds a throwaway "demo-shop" repo to Orca and opens it, because panel shots need an open workspace.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/assets/screenshots"
KEY="${PLUGIN_KEY:-local.command-queue}"
WAIT="${WAIT_SECONDS:-25}"
mkdir -p "$OUT"
command -v orca >/dev/null || { echo "orca CLI not on PATH" >&2; exit 1; }
[ -f "$ROOT/dist/cli.mjs" ] || (cd "$ROOT" && npm run build:cli)

DEMO="$(cd /tmp && pwd -P)/demo-shop"
rm -rf "$DEMO" && mkdir -p "$DEMO"
cp "$ROOT/scripts/demo-run.mjs" "$DEMO/"
cat >"$DEMO/package.json" <<'JSON'
{
  "name": "demo-shop",
  "private": true,
  "scripts": {
    "test": "node demo-run.mjs 240 400",
    "test:api": "node demo-run.mjs 180 400",
    "test:web": "node demo-run.mjs 120 400",
    "test:e2e": "node demo-run.mjs 60 400 9"
  }
}
JSON
(cd "$DEMO" && git init -q -b main && git add -A && git -c user.name=demo -c user.email=demo@example.com commit -qm init)
step() { local out; echo "-> $*"; out="$("$@" 2>&1)" || { echo "$out" >&2; echo "FAILED: $*" >&2; exit 1; }; }
orca repo list --json | grep -q "\"$DEMO\"" || step orca repo add --path "$DEMO" --json
step orca worktree activate --worktree "path:$DEMO" --json

PIDS=()
cleanup() {
  for p in "${PIDS[@]}"; do kill "$p" 2>/dev/null || true; done
  orca repo hide --repo "path:$DEMO" --json >/dev/null 2>&1 || true
}
trap cleanup EXIT

queue() { (cd "$DEMO" && node "$ROOT/dist/cli.mjs" run "$@" >/dev/null 2>&1) & PIDS+=("$!"); sleep 1; }
queue --queue=tests --slots=2 -- npm test
queue --queue=tests --slots=2 -- npm run test:api
queue --queue=tests --slots=2 -- npm run test:web
queue --queue=e2e --slots=1 -- npm run test:e2e
queue --queue=e2e --slots=1 --priority=gate -- npm run test:e2e

echo "Demo runs started; waiting ${WAIT}s for progress..."
sleep "$WAIT"

shot() {
  local res
  echo "-> shot $*"
  res="$(orca plugin shot "$KEY" "$@" --json 2>&1)" || { echo "$res" >&2; echo "FAILED: shot $*" >&2; exit 1; }
  echo "$res" | node -e 'const r=JSON.parse(require("fs").readFileSync(0,"utf8")).result; console.log(`${r.path} ${r.width}x${r.height}`); if (r.themeApplied === false) { console.error(`Theme not applied: ${r.themeReason}. Minimize the Orca window and run again.`); process.exit(1) }'
}
shot --window --theme dark --out "$OUT/01-queue-window-dark.png"
shot --window --theme light --out "$OUT/02-queue-window-light.png"
shot --panel queue --width 480 --theme dark --out "$OUT/03-queue-panel.png"
shot --panel queue --width 480 --theme dark --act '[{"press":{"text":"Lanes"}}]' --out "$OUT/04-lanes-panel.png"
shot --panel queue --width 480 --theme dark --act '[{"press":{"text":"Settings"}}]' --out "$OUT/05-settings-panel.png"
shot --status-bar --theme dark --out "$OUT/06-status-bar.png"

echo
echo "Saved to $OUT. Open every PNG and check it for host names, workspace names and paths you do not want public."
