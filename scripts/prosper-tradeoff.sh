#!/usr/bin/env bash
set -euo pipefail

TARGET="sam"
TITLE="tradeoff"
MODE="${1:-create}"
if [[ "$MODE" == "create" ]]; then
  shift || true
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    --target)
      TARGET="${2:-sam}"
      shift 2
      ;;
    --title)
      TITLE="${2:-tradeoff}"
      shift 2
      ;;
    *)
      shift
      ;;
  esac
done

BRIDGE_DIR="${PROSPER_TRADEOFF_LOCAL_DIR:-${HOME}/ClaudeCodexBridge/tradeoffs}"
T9_ROOT="${PROSPER_T9_ROOT:-/Volumes/T9}"
T9_DIR="${PROSPER_TRADEOFF_T9_DIR:-${T9_ROOT}/PROSPER_AI/tradeoffs}"
T9_MIRROR_AVAILABLE=0

mkdir -p "$BRIDGE_DIR"
if [[ -d "$T9_ROOT" && -f "$T9_ROOT/START_HERE.md" && -w "$T9_ROOT" ]]; then
  mkdir -p "$T9_DIR"
  T9_MIRROR_AVAILABLE=1
fi

slugify() {
  tr '[:upper:]' '[:lower:]' |
    sed -E 's/[^a-z0-9]+/-/g; s/^-+//; s/-+$//' |
    cut -c1-80
}

redact() {
  sed -E \
    -e 's/(sk-[A-Za-z0-9_-]{12,})/[REDACTED]/g' \
    -e 's/(sb_secret_[A-Za-z0-9_-]+)/[REDACTED]/g' \
    -e 's/(sb_publishable_[A-Za-z0-9_-]+)/[REDACTED]/g' \
    -e 's/(nvapi-[A-Za-z0-9_-]+)/[REDACTED]/g' \
    -e 's/(ghp_[A-Za-z0-9_]+)/[REDACTED]/g' \
    -e 's/(github_pat_[A-Za-z0-9_]+)/[REDACTED]/g' \
    -e 's/(Bearer )[A-Za-z0-9._~+\/=-]+/\\1[REDACTED]/g' \
    -e 's/(password|api[_-]?key|token|secret|service[_-]?role)([\"=: ]+)[^\" ,}]*/\\1\\2[REDACTED]/Ig'
}

run_section() {
  local label="$1"
  shift
  printf '\n### %s\n\n```text\n' "$label"
  ("$@" 2>&1 || true) | redact | sed -n '1,220p'
  printf '```\n'
}

git_state() {
  if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git status --short --branch
  else
    printf 'cwd is not a git repository: %s\n' "$(pwd)"
  fi
}

latest_file() {
  if [[ -L "$BRIDGE_DIR/LATEST.md" || -f "$BRIDGE_DIR/LATEST.md" ]]; then
    readlink "$BRIDGE_DIR/LATEST.md" 2>/dev/null || printf '%s\n' "$BRIDGE_DIR/LATEST.md"
  else
    ls -t "$BRIDGE_DIR"/*.md 2>/dev/null | grep -v '/LATEST.md$' | head -1 || true
  fi
}

case "$MODE" in
  latest)
    latest_file
    exit 0
    ;;
  show|resume)
    file="$(latest_file)"
    if [[ -z "${file:-}" || ! -f "$file" ]]; then
      echo "No Prosper tradeoff snapshot found."
      exit 1
    fi
    sed -n '1,260p' "$file"
    exit 0
    ;;
  create)
    ;;
  *)
    echo "Usage: prosper-tradeoff.sh create --target sam --title short-title | latest | show"
    exit 2
    ;;
esac

SUMMARY="$(cat | redact)"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
SLUG="$(printf '%s' "$TITLE" | slugify)"
[[ -n "$SLUG" ]] || SLUG="tradeoff"
OUT="$BRIDGE_DIR/${STAMP}-${TARGET}-${SLUG}.md"
T9_OUT="$T9_DIR/${STAMP}-${TARGET}-${SLUG}.md"

{
  printf '# Prosper Tradeoff Snapshot\n\n'
  printf 'Created: `%s`\n\n' "$STAMP"
  printf 'Target Agent: `%s`\n\n' "$TARGET"
  printf 'Resume Command: `Use prosper-tradeoff and resume latest.`\n\n'
  printf 'Snapshot File: `%s`\n\n' "$OUT"
  printf '## Current Thread Summary\n\n'
  if [[ -n "$SUMMARY" ]]; then
    printf '%s\n' "$SUMMARY"
  else
    printf 'No conversation summary was provided on stdin. Resume from live state only.\n'
  fi

  printf '\n## Live State\n'
  run_section "Timestamp" date -u
  run_section "Working Directory" pwd
  run_section "Git Status" git_state
  run_section "Redis Ping" redis-prosper PING
  run_section "Redis Fleet Agents" redis-prosper GET prosper:fleet:agents
  run_section "Redis Model Pins" redis-prosper HGETALL prosper:fleet:model_pins

  printf '\n### Agent Profiles\n\n```text\n'
  for agent in sam hanna burtha kayla oma maddi grok; do
    if command -v prosper-agent-bootpack >/dev/null 2>&1; then
      printf '%s ' "$agent"
      prosper-agent-bootpack "$agent" --profile 2>&1 | redact | tr '\n' ' '
      printf '\n'
    fi
  done | sed -n '1,120p'
  printf '```\n'

  run_section "Relevant Processes" sh -c "ps aux | grep -Ei 'codex|claude|copilot|grok|gemini|opencode|prosper' | grep -v grep"

  printf '\n## Resume Instructions\n\n'
  printf '1. Read this snapshot first.\n'
  printf '2. Verify live state before claiming anything is working.\n'
  printf '3. Continue from the next step in the thread summary.\n'
  printf '4. Keep named-agent identity separate from model/provider.\n'
} > "$OUT"

ln -sfn "$OUT" "$BRIDGE_DIR/LATEST.md"
if [[ "$T9_MIRROR_AVAILABLE" == "1" ]]; then
  cp "$OUT" "$T9_OUT"
  ln -sfn "$T9_OUT" "$T9_DIR/LATEST.md"
  printf 't9_mirror=%s\n' "$T9_OUT"
else
  printf 't9_mirror=skipped (canonical T9 unavailable or not writable)\n'
fi

printf 'created=%s\n' "$OUT"
printf 'target=%s\n' "$TARGET"
printf 'resume=Use prosper-tradeoff and resume latest.\n'
