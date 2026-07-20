#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

info() { printf '\033[1;34m[bootstrap]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[bootstrap]\033[0m %s\n' "$*"; }
fail() { printf '\033[1;31m[bootstrap]\033[0m %s\n' "$*"; exit 1; }

need() { command -v "$1" >/dev/null 2>&1 || fail "Missing dependency: $1"; }

info "Repository root: $ROOT"

need flutter
need dart

if ! command -v melos >/dev/null 2>&1; then
  info "Installing melos globally via dart pub..."
  dart pub global activate melos >/dev/null
  export PATH="$HOME/.pub-cache/bin:$PATH"
fi

info "Running melos bootstrap..."
melos bootstrap

info "Running melos analyze..."
melos run analyze || warn "analyze reported issues"

info "Running melos test..."
melos run test || warn "test reported failures"

if command -v uv >/dev/null 2>&1; then
  info "Setting up spikes/splendor_card_vision (uv sync)..."
  (cd spikes/splendor_card_vision && uv sync)
  info "Spike ready. Try: cd spikes/splendor_card_vision && uv run scv assets probe"
else
  warn "uv not found - skipping spike setup. Install: https://docs.astral.sh/uv/"
fi

info "Done."
info "Next steps:"
info "  * Flutter demo:  melos run demo:splendor"
info "  * Spike CLI:     cd spikes/splendor_card_vision && uv run scv --help"
