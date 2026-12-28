#!/usr/bin/env bash
# shellcheck disable=SC2088  # literal "~/..." strings are expected file content
# Smoke test: runs every roster command against a throwaway HOME.
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
ROSTER="$REPO/bin/roster"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
export HOME="$T/home"; mkdir -p "$HOME/.claude" "$HOME/.gemini"
unset ROSTER_HOME
pass=0
ok()   { pass=$((pass+1)); echo "ok   $*"; }
fail() { echo "FAIL $*" >&2; exit 1; }

echo "# existing user config must survive"
printf '# my rules\n' > "$HOME/.claude/CLAUDE.md"
: > "$HOME/.gemini/GEMINI.md"   # empty file may be replaced

"$ROSTER" init >/dev/null
[ -L "$HOME/agents/current" ] && ok "init creates current symlink" || fail "init"
[ "$(cat "$HOME/agents/current/VERSION")" = v0 ] && ok "v0 VERSION" || fail "VERSION"
[ "$(ls "$HOME/agents/current/agents" | wc -l | tr -d ' ')" = 7 ] && ok "7 agents" || fail "agent count"
"$ROSTER" init >/dev/null 2>&1 && fail "second init should refuse" || ok "second init refuses"

out="$("$ROSTER" link --dry-run)"
[ ! -e "$HOME/.claude/agents" ] && ok "dry-run changes nothing" || fail "dry-run wrote"
echo "$out" | grep -q "dry-run" && ok "dry-run reports" || fail "dry-run output"

"$ROSTER" link >/dev/null
[ "$(readlink "$HOME/.claude/agents")" = "$HOME/agents/current/agents" ] && ok "claude agents linked" || fail "claude link"
grep -q '^# my rules' "$HOME/.claude/CLAUDE.md" && grep -qF '@~/agents/current/AGENTS.md' "$HOME/.claude/CLAUDE.md" && ok "CLAUDE.md kept + import added" || fail "CLAUDE.md"
[ -L "$HOME/.gemini/GEMINI.md" ] && ok "GEMINI.md linked" || fail "gemini link"
grep -q '^subagent: true' "$HOME/.gemini/config/plugins/agent-roster/agents/planner.md" && ok "agy plugin generated" || fail "agy plugin"
"$ROSTER" link >/dev/null
[ "$(grep -cF '@~/agents/current/AGENTS.md' "$HOME/.claude/CLAUDE.md")" = 1 ] && ok "link is idempotent" || fail "duplicate import"

mkdir -p "$HOME/.codex"; printf 'keep me\n' > "$HOME/.codex/AGENTS.md"
"$ROSTER" link | grep -q "SKIPPED $HOME/.codex/AGENTS.md" && ok "non-empty file is skipped" || fail "overwrote codex file"
[ "$(cat "$HOME/.codex/AGENTS.md")" = "keep me" ] && ok "codex file untouched" || fail "codex content"

"$ROSTER" new v1 >/dev/null
grep -q '^\*\*Version:\*\* v1' "$HOME/agents/versions/v1/AGENTS.md" && ok "new stamps version" || fail "new"
"$ROSTER" new v1 >/dev/null 2>&1 && fail "duplicate new should refuse" || ok "duplicate new refuses"
"$ROSTER" new ../evil >/dev/null 2>&1 && fail "path traversal accepted" || ok "bad version name refused"
"$ROSTER" use v1 >/dev/null
[ "$(basename "$(readlink "$HOME/agents/current")")" = v1 ] && ok "use switches" || fail "use"
grep -q 'agent-roster (v1)' "$HOME/.gemini/config/plugins/agent-roster/plugin.json" && ok "use regenerates agy plugin" || fail "agy regen"
"$ROSTER" rollback >/dev/null
[ "$(basename "$(readlink "$HOME/agents/current")")" = v0 ] && ok "rollback" || fail "rollback"
"$ROSTER" diff v0 v1 | grep -q 'Version' && ok "diff" || fail "diff"
"$ROSTER" status >/dev/null && "$ROSTER" list >/dev/null && "$ROSTER" traces >/dev/null && ok "status/list/traces" || fail "read commands"

"$ROSTER" unlink >/dev/null
[ ! -e "$HOME/.claude/agents" ] && [ ! -e "$HOME/.gemini/GEMINI.md" ] && [ ! -d "$HOME/.gemini/config/plugins/agent-roster" ] && ok "unlink removes links" || fail "unlink"
! grep -qF '@~/agents/current/AGENTS.md' "$HOME/.claude/CLAUDE.md" && grep -q '^# my rules' "$HOME/.claude/CLAUDE.md" && ok "unlink restores CLAUDE.md" || fail "unlink CLAUDE.md"
[ "$(cat "$HOME/.codex/AGENTS.md")" = "keep me" ] && [ -d "$HOME/agents/versions/v1" ] && ok "unlink keeps user data" || fail "unlink data"

echo "# custom ROSTER_HOME"
export ROSTER_HOME="$HOME/work/crew"
"$ROSTER" init >/dev/null
grep -q '~/work/crew/current/AGENTS.md' "$ROSTER_HOME/current/AGENTS.md" && ok "paths rewritten for ROSTER_HOME" || fail "ROSTER_HOME paths"

echo "$pass checks passed"
