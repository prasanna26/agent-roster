# Trace format

Traces live in `~/agents/traces/<agent>/`, outside the versions, so they survive upgrades and rollbacks.

## `log.jsonl` — one line per task

Agents append with a heredoc so quoting is safe:

```bash
cat >> ~/agents/traces/planner/log.jsonl <<'EOF'
{"ts":"2026-12-28T17:20:00Z","version":"v0","tool":"claude-code","agent":"planner","project":"~/code/myapp","task":"plan v2 onboarding","routed_by":"chief-of-staff","outcome":"partial","handoffs":["architect"],"deviations":"skipped brownfield read — repo too large","friction":"no guidance on how much code to read before planning","self_score":3,"detail":"2026-12-28-onboarding.md"}
EOF
```

| Field | Meaning |
|---|---|
| `ts` | UTC timestamp (`date -u +%Y-%m-%dT%H:%M:%SZ`) |
| `version` | Active roster version (`~/agents/current/VERSION`) |
| `tool` | `claude-code`, `antigravity`, `gemini`, `codex`, `other` |
| `agent` | Agent name |
| `project` | Path or name of what was worked on |
| `task` | One line |
| `routed_by` | Who sent the work (`chief-of-staff`, `user`, another agent) |
| `outcome` | `done`, `partial`, `blocked`, `abandoned` |
| `handoffs` | Agents the work was passed to |
| `deviations` | Where the agent departed from its brief or spec, and why |
| `friction` | What slowed it down or was missing from its instructions — **the most useful field** |
| `self_score` | 1–5 |
| `detail` | Filename of the detail note, or `null` |

## Detail notes

For non-trivial tasks: `~/agents/traces/<agent>/YYYY-MM-DD-<slug>.md` with the brief received, approach, key decisions and rejected alternatives, and what the agent would change in its own instructions.

## Other files the template uses

| File | Owner | Purpose |
|---|---|---|
| `traces/chief-of-staff/board.md` | chief-of-staff | Active work, owners, flags |
| `traces/chief-of-staff/ideas.md` | chief-of-staff | Running list of setup improvements |
| `traces/marketing/voice.md` | marketing | Your writing samples and style notes |
| `traces/marketing/calendar.md`, `results.md` | marketing | Content plan and what performed |
| `traces/product/portfolio.md` | product | One section per app: status, bet, metric |
| `traces/architect/setups/<name>/` | architect | Shareable setup packs |

## Quick analysis without an AI

```bash
# outcomes per agent
cat ~/agents/traces/*/log.jsonl | jq -r '[.agent,.outcome] | @tsv' | sort | uniq -c

# all friction from the last 7 days
cat ~/agents/traces/*/log.jsonl | jq -r --arg since "$(date -u -v-7d +%F 2>/dev/null || date -u -d '7 days ago' +%F)" 'select(.ts >= $since) | "\(.agent): \(.friction)"'
```
