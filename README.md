# Agent skills

Personal skills for coding agents ([Claude Code](https://claude.com/claude-code), [Kimi Code](https://github.com/MoonshotAI/kimi-code), [Codex CLI](https://github.com/openai/codex), [GitHub Copilot CLI](https://github.com/github/copilot-cli), [Cursor](https://cursor.com), [Gemini CLI](https://github.com/google-gemini/gemini-cli), [Junie](https://www.jetbrains.com/junie/), [Pi](https://github.com/badlogic/pi-mono), [Qwen Code](https://github.com/QwenLM/qwen-code), [opencode](https://opencode.ai)) built around one idea:
**separate exploring, planning, and executing** so each step runs on the cheapest model that can do it.

```
/ask  ──►  /plan-task  ──►  /run-plan   (on the recommended model)
           /pr-triage  ──►  /run-plan  ──►  push  ──►  /pr-resolve

Existing uncommitted diff ─► /review-loop ─► fresh Copilot review ─► validate findings
                                      ▲                            │
                                      └── re-review ◄── fix + checks ◄┘
                                      └► clean / capped / blocked
```

Plans are written as markdown into `plan/` in your repo. They are meant to be read in your editor,
left untracked (never committed), and never gitignored — so they stay visible and navigable in the IDE.
Large tasks may be split into an index file plus ordered part files, so each chunk is planned,
reviewed, and executed on its own. Every plan file ends with a **How to execute** footer, so the
next step is always stated in the file itself: fill in any `→ Decision:` answers, then run
`/run-plan` (it defaults to the newest draft in `plan/`).

## Choosing a workflow

This repository's lightweight workflow fits clear implementation work, especially when model-tier
recommendations, scoped execution, verification, and execution logs are the main requirements.
For work whose main risk is unclear design or assumptions shared by the drafting conversation,
an independent-review workflow may fit better.

[Elephant-Goldfish Model (EGM)](https://egm.dev/) is a separate open-source plugin that drafts
with full project context and reviews the resulting document with fresh, isolated reviewers.
Its commands are provided by the [EGM plugin](https://github.com/google/elephant-goldfish-model),
and Goldfish reviews require an agent with fresh-context subagent support.

```text
Task
│
├─ Clear, localized implementation
│  └─ /ask → /plan-task → /run-plan
│
├─ Small bug fix or refactor where independent review is worth the overhead
│  └─ /egm-lite → checklist → execute → independent diff review
│
└─ Uncertain requirements, consequential trade-offs, or cross-cutting design
   └─ /egm-brainstorm → /egm-draft → /egm-review → implementation
```

Use full EGM for uncertain or consequential changes such as public APIs, migrations, concurrency,
or shared-state design. Use `/egm-review` alone when an existing design or plan needs an independent
readiness review. Use `/egm-lite` for small iterations and bug fixes that need a lightweight checklist
and independent spec or diff review without a formal design document. A reproducible, well-understood,
localized fix can still use the lightweight `/plan-task` path above. For a live fix-and-re-review
loop over an existing uncommitted diff, use `/review-loop`; PR feedback remains with `/pr-triage`
and `/pr-resolve`.

## Skills

| Command | What it does | Writes |
|---|---|---|
| `/ask <question>` | Read-only exploration and Q&A. Answers with `path:line` evidence. Never edits, never offers to. | nothing |
| `/plan-task <goal>` | Writes an implementation plan grounded in the real code, with an **Implementation quality** contract for behavior-changing work plus a per-step **model tier recommendation** (small / standard / large / frontier) and compatible provider/model range. Can reuse a prior `/ask` from the same session as its Context. Large or complex tasks are split into an index file plus ordered part files — the skill proposes a default breakdown and waits for your confirmation before writing anything. | `plan/<date>-<slug>.md`, or an index + `plan/<date>-<slug>-NN-<part>.md` parts for large tasks |
| `/run-plan [file]` | Executes a plan from `plan/` step by step (newest draft by default). Multi-file plan sets are executed part by part in index order — earliest draft part by default — with progress recorded back into the index. Hard-stops if decisions are blank, its model tier is too low, or a behavior-changing plan lacks a concrete implementation-quality contract. Runs the plan's verification and quality review, then writes `Status:` and an execution log back into the plan file. Never commits or touches GitHub. | `plan/<file>.md` (status + log; part progress also noted in the index) |
| `/review-loop [--max-rounds N]` | Reviews existing uncommitted changes through fresh GitHub Copilot rounds carried by Rex. Validates blocker/important findings against the code, makes minimal fixes, runs checks, and re-reviews for up to five rounds by default until clean or a bounded stop. Minor/nit findings do not block completion. | Working-tree fixes + retained Rex review panes |
| `/pr-resolve` | The only skill that writes to GitHub. After `/run-plan` finished a `pr-<n>-review` plan and the fix is pushed, builds a reply for every thread from the plan's verdicts (fixed → "Fixed in `<sha>`" + resolve; not-valid / question / out-of-scope → drafted reply, left open for the reviewer), **previews the full list and asks for confirmation**, posts, and logs the result into the plan. `--dry-run` previews only. Depends on `pr-triage/` being installed alongside it. | `plan/<file>.md` (resolution log) + GitHub replies |
| `/pr-triage` | Run from a branch with an open PR. Fetches **all** review feedback in one call, judges each comment's validity against the code (valid / partial / not valid / question / out of scope), clusters by root cause regardless of order, and writes a resolution plan with a tier and compatible provider/model range. Never edits code, replies, or resolves threads. | `plan/<date>-pr-<n>-review.md` |
| `/agents-init` | Initialize or convert a project's agent guide files. Creates a canonical `AGENTS.md` and relative symlinks for `CLAUDE.md`, `GEMINI.md`, `COPILOT.md`, and `.github/copilot-instructions.md` so the project works with Claude, Gemini, Copilot, and other agents. | `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `COPILOT.md`, `.github/copilot-instructions.md` |

### Decisions are made while planning, never while executing

Plans separate three kinds of uncertainty:

- **Decisions** (what to build) — the planner asks you *before* writing the file. Only ones you explicitly defer land in the plan's **Needs your decision** section, each with a blank `→ Decision:` line.
- **Assumptions** — stated defaults with a fallback ("Assumed X; if wrong, step 4 becomes Y"). The executor follows them and logs it.
- **Execution-time unknowns** — written as conditional steps, never as questions.

`/run-plan` has a hard gate: it refuses to start while any `→ Decision:` line is blank, and won't accept "use your judgment". Answer in the file (you're reading it in your editor anyway) or in chat — it writes your answer into the file and proceeds. This keeps decisions with the model that had the full context, and keeps the cheap executor from guessing.

### Implementation quality is planned, not improvised

For behavior-changing work, `/plan-task` and `/pr-triage` record the behavior's
owner, the existing pattern to reuse, any boundary or test seam that is
actually justified, and behavior-focused tests. `/run-plan` treats that
contract as a hard gate and reviews the result against it before marking the
plan done. This avoids both shortcut injection and ceremonial “SOLID/DRY”
abstractions: fully mechanical work can explicitly mark the contract not
applicable, while a behavior-changing legacy plan without it must be replanned.

Each skill is restricted through `allowed-tools` in its frontmatter, so on agents that enforce that frontmatter the "read-only" / "only writes to `plan/`" guarantees are backed by the permission system, not just by prompt wording. On agents without frontmatter enforcement, the guarantees are prompt-level only.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/bopbi/agent-skills/HEAD/install.sh | bash
```

Or clone the repo and run `./install.sh`. For a git-based one-liner, use:

```bash
curl -fsSL https://raw.githubusercontent.com/bopbi/agent-skills/HEAD/install-git.sh | bash
```

Either way, the script copies the skills into every agent it finds (`~/.claude/skills/`, `~/.agents/skills/`, `~/.codex/skills/`, `~/.copilot/skills/`, `~/.cursor/skills/`, `~/.gemini/skills/`, `~/.gemini/config/skills/`, `~/.junie/skills/`, `~/.pi/agent/skills/`, `~/.qwen/skills/`, `~/.config/opencode/skills/`), and copies their shared `MODEL_TIERS.md` policy into a `model-tier-data/` subdirectory inside each skills directory: skills already there are left alone, same-named ones are merged over, and re-running updates the copies. The `install-git.sh` variant requires git.

`/pr-triage` and `/pr-resolve` need the [GitHub CLI](https://cli.github.com/) (`gh auth login`) and `jq`.

`/review-loop` needs the [Rex CLI](https://www.superlogical.com/rex/docs/automate/cli), an authenticated GitHub Copilot CLI, a live Rex server and session, and either the installed/advertised Rex skill or the `rex skill show` guide fallback. The Rex desktop app is optional. Callers outside a Rex terminal must select a target session explicitly when more than one is available.

## Model recommendation rubric

Model-tier data is generated from the canonical `MODEL_TIERS.md`. To update it,
edit that file, run `scripts/sync-model-tiers.sh`, and confirm
`scripts/sync-model-tiers.sh --check` passes.

<!-- BEGIN GENERATED MODEL-TIER POLICY -->
**Policy source:** This block is generated from `MODEL_TIERS.md`; do not edit
it in this consumer.

Plans recommend the cheapest **tier** that can reliably execute each step or
cluster, judged by ambiguity and blast radius rather than feature importance.
A task is not mechanical merely because its file list is short or its intended
outcome is clear: new production behavior, a dependency boundary or test seam,
and non-trivial test design require at least **standard**. Reserve **small**
for isolated, fully specified mechanical work.
Every recommendation also emits a **compatible model range**: one model from
each supported provider at that tier. The tier is the requirement, not the
provider that created the plan, so execution may switch providers when the
selected model is listed for, or verified above, the required tier.
On every plan creation, update, or refinement, recalibrate the **Model
recommendation** from the final plan and this current policy: rebuild the
overall tier and rationale, compatible model range, and applicable per-step,
per-part, or per-cluster overrides, including any policy-defined
reasoning-effort qualifiers. Remove stale overrides and effort qualifiers
instead of carrying them forward.

| Tier | Use for | Claude | OpenAI | Google | Kimi (Moonshot) | Qwen (Alibaba) | Grok (xAI) |
|---|---|---|---|---|---|---|---|
| small | isolated, fully specified mechanical work only: renames, nits, boilerplate, mirrored tests; never new behavior, dependency seams, or test strategy | `claude-haiku-5-5` | `gpt-6-luna` | `gemini-3.5-flash-lite` | `kimi-k3.1-pro` with `reasoning_effort: "low"` (lowest-cost current model, not a small-capability model) | `qwen3.8-flash` | `grok-build-0.1` |
| standard | default: 2–5 files, clear requirement, established pattern; minimum for new behavior, dependency boundaries, or non-trivial test design | `claude-sonnet-5-5` | `gpt-6.1-terra` | `gemini-4-hydrogen` | `kimi-k3.1-pro` with `reasoning_effort: "high"` | `qwen3.7-plus` | `grok-4.6` |
| large | cross-cutting or ambiguous: shared state, concurrency, unfamiliar code | `claude-opus-5-5` | `gpt-6.2-sol` | `gemini-4-neon` | `kimi-k3.1-pro` with `reasoning_effort: "max"` | `qwen4-max` | `grok-4.7` |
| frontier | genuinely hard and costly to get wrong | `claude-fable-5-2` (max effort) | `gpt-6.3-astra` | `gemini-4-carbon` (highest reasoning effort) | `kimi-k3.1-pro` with `reasoning_effort: "max"` (no separate frontier model) | `qwen4-max` (no higher general-purpose production API model) | `grok-4.7` (no higher general-purpose production API model) |

Model IDs are current as of **December 2026**. Providers ship often, so
verify current availability before relying on an exact ID. Default to
**standard** unless work is isolated and fully mechanical (small), or
cross-cutting or ambiguous (large); use frontier only when large is
insufficient and mistakes would be unusually costly.
<!-- END GENERATED MODEL-TIER POLICY -->

## License

MIT
