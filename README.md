# agent-roster

**One versioned team of AI agents, shared by Claude Code, Antigravity, Gemini CLI and Codex — that writes down how it works so it can get better every week.**

Most people's agent setup is scattered: a `CLAUDE.md` here, a `GEMINI.md` there, a few subagents nobody remembers writing, and no idea which prompt change made things better or worse. agent-roster puts it all in one folder:

- **One roster for every tool.** A master `AGENTS.md` plus one file per agent. Claude Code, Antigravity, Gemini CLI and Codex all read the same files through symlinks.
- **A Chief of Staff.** The default mode of every session. It routes work to specialists, keeps a board of what's in flight, and flags contradictions and drift instead of letting them slide.
- **Traces.** Every agent appends one JSON line per task — outcome, deviations, and *friction* (what was missing from its instructions).
- **A weekly review.** The Chief of Staff reads the traces and writes a short report: what worked, what hurt, and the exact prompt edits to make next.
- **Versions.** The whole roster is versioned as a unit (`v0`, `v1`, …). Try a change, compare, roll back in one command.

`roster` itself is a ~300-line bash script with no dependencies. It only creates folders and symlinks; you can read it in five minutes.

> **Status: early (0.1).** The structure and CLI are tested; the agent prompts are a starting point, not a finished product. Expect to edit them — that's the point.

---

## Quick start

```bash
git clone https://github.com/prasanna26/agent-roster.git
cd agent-roster
ln -s "$PWD/bin/roster" ~/.local/bin/roster   # or anywhere on your PATH

roster init              # creates ~/agents with v0 of the roster
roster link --dry-run    # shows exactly what it will touch
roster link              # connects your tools
roster status
```

Then open a new session in your tool and give it real work. In Claude Code the agents show up as subagents (`/agents`); in Antigravity start with `agy --agent chief-of-staff`.

**Personalize first:** edit `~/agents/versions/v0/AGENTS.md` section 6 (who you are, which skills/commands your tools have) and `traces/marketing/voice.md` (a few posts you've written) before relying on it.

---

## The roster

| Agent | Does |
|---|---|
| **chief-of-staff** | Routes tasks to the right agents with a written brief, tracks them on a board, mediates disagreements, flags contradictions and deviations, runs the weekly review, proposes improvements to the setup |
| **planner** | A *panel*: framer, greenfield builder, brownfield steward, product lens, skeptic, pragmatist. Classifies the work as greenfield/brownfield, collects each view, merges them into one sequenced plan with dissents kept visible |
| **architect** | System design, tech choices, decision records, and reproducible/shareable "setup packs" |
| **frontend-engineer** | UI, client state, accessibility, responsive behavior; verifies in a real browser |
| **backend-engineer** | APIs, data, auth, jobs, integrations; security and reversible migrations by default |
| **product** | Acts as Chief Product Officer: what to build and why, scope cuts, specs, one success metric per launch |
| **marketing** | Positioning and launch plans; drafts X and LinkedIn posts in *your* voice. **Drafts only — never posts** |

Add your own: drop a file in `~/agents/versions/<v>/agents/<name>.md` (same frontmatter as the others), add a row to the roster table in `AGENTS.md`, and run `roster link`.

## How it fits together

```
~/agents/
├── current -> versions/v1         # what every tool reads
├── versions/
│   ├── v0/                        # immutable once used
│   └── v1/
│       ├── AGENTS.md              # roster, routing, trace protocol, ground rules
│       ├── CHANGELOG.md
│       └── agents/*.md            # one file per agent
├── traces/<agent>/log.jsonl       # shared across versions; each line records its version
├── traces/<agent>/*.md            # detail notes for bigger tasks
└── reviews/2026-W52.md            # weekly Chief of Staff reviews
```

```mermaid
flowchart LR
  you([You]) --> cos[Chief of Staff]
  cos -->|brief| p[planner] & a[architect] & fe[frontend] & be[backend] & pr[product] & m[marketing]
  p & a & fe & be & pr & m -->|trace| t[(traces/)]
  cos -->|trace| t
  t -->|weekly| rev[review] -->|proposes| v[next version]
  v --> cos
```

## Tool support

| Tool | How `roster link` connects it | Agents are… |
|---|---|---|
| **Claude Code** | Appends `@~/agents/current/AGENTS.md` to `~/.claude/CLAUDE.md`; symlinks `~/.claude/agents → ~/agents/current/agents` | Native subagents |
| **Antigravity (`agy`)** | Symlinks `~/.gemini/GEMINI.md`; generates a plugin at `~/.gemini/config/plugins/agent-roster/` | Native subagents (generated copies; regenerated on `use`/`rollback`) |
| **Gemini CLI** | Symlinks `~/.gemini/GEMINI.md` | Roles the model adopts by reading the agent file |
| **Codex** | Symlinks `~/.codex/AGENTS.md` | Roles the model adopts by reading the agent file |

`link` never overwrites a file or folder that has content — it skips it and tells you. `roster unlink` removes only what `link` created.

## Commands

```
roster init                 create ~/agents with v0 from the bundled template
roster link [--dry-run]     connect your tools to the active version
roster unlink [--dry-run]   undo link (your agents, versions and traces stay)

roster status               active version, links, trace counts, last review
roster list                 list versions
roster new v1 [from]        copy a version to start the next one
roster use v1               switch versions
roster rollback             back to the previous version
roster diff v0 [v1]         what changed between versions

roster traces               trace lines per agent
roster review [claude|agy]  run the weekly review headlessly
```

Set `ROSTER_HOME` to keep the roster somewhere other than `~/agents`.

## Traces

Each agent appends one line when it finishes a task:

```json
{"ts":"2026-12-28T17:20:00Z","version":"v0","tool":"claude-code","agent":"architect","project":"~/code/myapp","task":"design auth","routed_by":"chief-of-staff","outcome":"done","handoffs":["backend-engineer"],"deviations":"none","friction":"unclear whether multi-tenant","self_score":4,"detail":"2026-12-28-myapp-auth.md"}
```

`friction` is the field that matters: it's the agent telling you what its instructions were missing. The weekly review mostly turns repeated friction into prompt edits. Full spec: [docs/traces.md](docs/traces.md).

## The improvement loop

1. Work normally for a week.
2. `roster review` (or ask the Chief of Staff). It writes `reviews/YYYY-Www.md` with per-agent stats, patterns, and ranked, concrete edits.
3. `roster new v1`, apply the edits you agree with to `versions/v1`, note them in its CHANGELOG.
4. `roster use v1`. If it's worse, `roster rollback`. Traces carry the version, so the next review can compare.

To run the review on a schedule, see [docs/scheduling.md](docs/scheduling.md).

## Safety

- `roster` makes no network calls, needs no sudo, and installs nothing. Everything it writes is inside `ROSTER_HOME` plus the links listed above.
- `roster review` is the one command that runs an AI unattended: it runs `claude -p` (or `agy -p`) inside `ROSTER_HOME` with file edits auto-approved. Read the prompt in `bin/roster` before scheduling it.
- The template's ground rules tell every agent never to post, send, push, deploy, or spend without your explicit OK, and the marketing agent only drafts. Those are instructions to a model, not hard guarantees — keep your tools' own permission settings on.
- Traces are plain files on your machine. Agents are told never to write secrets into them; check before you share a trace folder.

## Limitations

- Claude Code subagents can't start other subagents, so the main session does all delegation.
- Gemini CLI and Codex have no native subagents here; agents are roles the model reads and plays.
- The Antigravity plugin format comes from Antigravity's bundled docs and may change.
- Tested on macOS and Linux (bash 3.2+). Windows: use WSL.

## Contributing

Issues and PRs welcome — especially better agent prompts backed by traces ("this edit cut `partial` outcomes for planner from 6 to 1"), and adapters for more tools. Run `tests/smoke.sh` before opening a PR.

## License

MIT
