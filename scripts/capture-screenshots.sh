#!/usr/bin/env bash
# Captures listing screenshots from the mock scenarios in src/panel/panel.check.ts (no real hosts, repos or runs).
# Needs a desktop Orca with its window minimized, and macOS `sips` for the 1600x1000 listing canvas.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/assets/screenshots"
mkdir -p "$OUT"
command -v orca >/dev/null || { echo "orca CLI not on PATH" >&2; exit 1; }

shoot() {
  local scenario="$1" theme="$2" bg="$3"
  local panel="$OUT/panel-$scenario.png" listing="$OUT/listing-$scenario.png"
  echo "-> $scenario"
  orca plugin shot "$ROOT" --scenario "$scenario" --theme "$theme" --width 560 --height 940 --out "$panel" --json
  # Listing screenshots must be at least 1280x800, so the panel sits centred on a 1600x1000 canvas.
  sips --padToHeightWidth 1000 1600 --padColor "$bg" "$panel" --out "$listing" >/dev/null
  sips -g pixelWidth -g pixelHeight "$listing" | tail -2
}

shoot queue dark 1E1E22
shoot queue-light light F4F4F5
shoot lanes dark 1E1E22
shoot hosts dark 1E1E22
shoot settings dark 1E1E22

echo
echo "Saved to $OUT. Each listing-*.png must be at most 1536 KB:"
ls -l "$OUT"/listing-*.png
