# Add a local-model planning skill

- **Status:** draft
- **Created:** 2026-12-30
- **Source:** user request and plan review feedback

## Goal

Add a sibling `/plan-task-local` skill that produces explicit, modular plan files for execution by local coding models such as Qwen4 35B A3B and Muse Glimmer 1.5. First convert recommendations to suggested model names in part 00, then ship and verify the forked skill in part 01, and separately evaluate it against `/plan-task` with repeated paired executions in part 02.

## Context

- `/plan-task` already provides the read-only planning workflow, hard rules, decision gates, implementation-quality contract, single-file and multi-file templates, and canonical model recommendations (`plan-task/SKILL.md:15-21`, `plan-task/SKILL.md:48-56`, `plan-task/SKILL.md:94-320`). The fork reuses that behavior with a more explicit local-execution format.
- `/run-plan` loads the index and executes one selected part at a time (`run-plan/SKILL.md:13-18`, `run-plan/SKILL.md:55-59`). Its preflight also loads the canonical model-tier policy and checks applicable repository instructions (`run-plan/SKILL.md:20-37`).
- `/run-plan` permits minor premise drift to receive the smallest correct fix, while material deviations stop execution (`run-plan/SKILL.md:39-47`). Evaluation therefore distinguishes a shifted line number from a removed target symbol.
- Generated model-tier consumers are listed both in `scripts/sync-model-tiers.sh:8-12` and `MODEL_TIERS.md:16-20`; repository instructions also enumerate them (`AGENTS.md:14-18`). All three lists must include the new consumer. The current `scripts/sync-model-tiers.sh --check` passes.
- The README presents the planning workflow and skill catalog (`README.md:6-16`, `README.md:49-58`), so it owns workflow-selection guidance.
- Both installers and the tarball builder discover every top-level directory containing `SKILL.md` (`install.sh:75-82`, `install-git.sh:62-71`, `make-tarball.sh:7-17`). Adding the sibling directory requires no installer discovery change.
- Direct invocation of `install-git.sh` selects the adjacent checkout (`install-git.sh:38-48`); its git path runs only when no adjacent skill checkout is found (`install-git.sh:49-60`). Distribution verification must therefore invoke it through standard input and point `REPO_URL` at a temporary committed snapshot.
- Skill bodies must remain agent-neutral and retain self-sufficient hard rules (`AGENTS.md:32-44`).
- `opencode` v2.5.1 and `lms` are the selected evaluation tools. Part 02 names the targets Qwen4 35B A3B and Muse Glimmer 1.5, fills command-specific runtime-ID placeholders at execution time, pins both targets to a 16,384-token context, and loads one target at a time.
- Every opencode invocation in part 02 uses `--standalone` with a temporary `HOME`, allowing evaluation to use isolated installed-skill directories and avoiding the managed-service port collision observed with a changed `HOME`.
- Part 02 creates a small temporary Python project with standard-library `unittest` tests for its behavior and stale-anchor cases; this repository is the mechanical evaluation repository. All model calls run from disposable copies, and each local target must pass a 16,384-token one-step `/run-plan` preflight with only the intended loaded instance and context confirmed through `lms ps` before and after the call.
- The working tree contained only the untracked `plan/` directory when this revision was written. The original single-file plan is updated in place as this index.

## Non-goals

- Creating a local-specific executor fork; the shared `/run-plan` change is limited to name-based recommendation matching and legacy-ID compatibility in part 00.
- Adding local models, new tier mappings, new providers, or new tier meanings to the generated model-tier matrix.
- Detecting installed, loaded, or provider-available models to produce a plan's model recommendation.
- Changing installer or tarball discovery logic.
- Refactoring `/plan-task` to share body text with the fork; a one-line skill-selection exclusion in its frontmatter is in scope.
- Committing evaluation reports, generated plans, or test scaffolding to the real source repository.
- Claiming that a plan format proves a universal capability tier for every local model.

## Approach

Create `plan-task-local/SKILL.md` as a focused fork of `plan-task`, preserving its safety rules and compatibility with `/run-plan`. Add a local execution profile and explicit execution units containing read sets, stable anchors, changes, preserved behavior, verification, and mismatch handling.

Any capable planner can write the plan; the target local model is only the executor. Use smaller plan parts to control context consumption instead of placing all added detail in one long file. Keep the existing requirement to propose and confirm a multi-file breakdown, but consider a split at roughly six or more steps, multiple subsystems, or a read set that exceeds the target's known effective context.

```text
fixed capable planner (hosted or local)
        |
        v
/plan-task or /plan-task-local
        |
        +-- index: shared goal, decisions, target profile, ordered parts
        |
        +-- current part only: named reads -> anchored edit -> verification
        |
        v
/run-plan on the selected local executor, one fresh session per run
```

The existing **Model recommendation** remains a provider-neutral complexity recommendation for `/run-plan`; the local profile separately records the intended executor. Part 00 changes compatible ranges to suggested model names and updates `/run-plan` to match those names while accepting legacy exact IDs. Recommendations use the canonical policy and user-supplied target without machine-availability preflights. When `/run-plan` cannot classify that executor, the user explicitly confirms continuation under the existing preflight behavior.

Parts 00 and 01 are independently shippable in dependency order. Part 02 owns real-model evaluation and refinement so an unavailable runner or a failed evaluation threshold does not erase part 01's verified result.

## Implementation quality

- **Responsibility and integration:** `MODEL_TIERS.md` owns the name-based recommendation format, and `run-plan/SKILL.md` owns name/legacy-ID preflight matching in part 00. `plan-task-local/SKILL.md` owns local-model planning guidance in part 01. `scripts/sync-model-tiers.sh` continues to own generated policy synchronization, `MODEL_TIERS.md` remains the canonical consumer inventory and policy source, `README.md` owns workflow selection, and `/run-plan` remains the sole execution workflow.
- **Reuse and boundaries:** Reuse the existing synchronizer and higher-tier/unknown-tier preflight behavior. Copy the established hard rules, decision handling, quality gates, plan naming, name-based recommendation format, and execution footer from the updated `/plan-task`. Limit variant-specific changes to local context management, step specificity, splitting guidance, triggering metadata, and profile fields. Do not introduce a shared include system, model registry, or helper abstraction.
- **Testability and behavior:** Name-based and legacy-ID preflight scenarios must both pass before the fork is created. Distribution checks must independently prove each required archive member and exercise the real git acquisition path. Evaluation must use identical fixed planner, task input, exploration transcript, committed starting revision, execution tools, pinned context and other model settings, timeout limits, and fresh-session conditions within each matched pair. Real LM Studio and opencode processes are the external-collaborator seam; no simulated executor is acceptable.
- **Not applicable:** The skill and documentation changes have no production runtime dependency. The evaluation's observable outcomes and thresholds are defined in part 02 rather than through a new permanent test framework.

## Parts

1. [ ] [Part 00 — Recommendation format](2026-12-30-plan-task-local-skill-00-recommendation-format.md) — convert recommendations to suggested model names, synchronize consumers, and update `/run-plan` matching. Depends on: none.
2. [ ] [Part 01 — Skill and distribution](2026-12-30-plan-task-local-skill-01-skill-distribution.md) — fork the updated planner, then create, register, document, and verify the sibling skill. Depends on: part 00.
3. [ ] [Part 02 — Paired evaluation](2026-12-30-plan-task-local-skill-02-paired-evaluation.md) — run repeated matched local-model comparisons and bounded refinement. Depends on: part 01.

## Assumptions

- `plan-task-local` and the planning-only first iteration remain the chosen names and scope; if either changes, update the affected names before part 01 step 1.
- Effective local-model context limits are unknown; generated plans use the small-part default until the user supplies a limit, and evaluation pins both models to 16,384 tokens so context is identical across all paired runs.
- Part 00 intentionally changes the canonical recommendation format and `/run-plan`; it preserves tier meanings, provider coverage, tier assignments, and legacy-plan compatibility. If the synchronizer reports pre-existing drift before part 00, stop and report it instead of overwriting unrelated content.
- Temporary git commits are authorized only inside disposable snapshots where a committed source is required. Do not stage or commit the real checkout.

## Needs your decision

None.

## Risks

- **Detail increases context pressure:** enforce small parts, minimal read sets, and concise anchors; report token/context measurements when opencode exposes them.
- **Fork drift:** preserve the original structure and keep variant-specific guidance clearly separated.
- **Ambiguous skill selection:** the general skill's description explicitly excludes local-executor requests.
- **False distribution positives:** use exact, independent archive checks and `set -euo pipefail`; force `install-git.sh` to clone a committed snapshot containing the new skill.
- **Unfair comparisons:** use one fixed planner, identical exploration input, three matched repetitions, fresh sessions, and the same model settings.
- **Incorrect stale-anchor expectations:** shifted lines require continuation; removed symbols require a stop before implementation edits.
- **Unbounded refinement:** permit at most two refinement rounds after the initial matrix, then record a blocker if thresholds still fail.
- **Evaluation availability and interruption:** startup or model-load failure blocks part 02 and does not substitute static checks for real execution. Every invocation has a timeout, and a durable ledger permits a restarted driver to skip completed runs without continuing an old model session.

## Model recommendation

- **Overall tier:** standard — the final work combines a synchronized recommendation-format change, execution-preflight compatibility, a fully specified prompt fork and distribution changes, and a separately specified behavioral evaluation; no step requires cross-cutting production design.
- **Compatible model range:** Claude Sonnet 5.5; OpenAI GPT-6.1 Terra; Google Gemini 4 Hydrogen; Kimi (Moonshot) Kimi K3.1 Pro with `reasoning_effort: "high"`; Qwen (Alibaba) Qwen3.7 Plus; Grok (xAI) Grok 4.6.
- **Execution compatibility:** Match a listed provider/suggested model name, use legacy exact-ID compatibility for older plans, or select a verified higher-tier model under canonical policy. No local or provider model-availability check is required. Record the actual provider, suggested model name, runtime ID when available, and tier in each part's execution log.

## How to execute

Run `/run-plan` with this index file when ready. It executes part 00 first, then part 01 on a later invocation; part 02 runs only when separately selected or when it is the earliest pending part. No part has an open decision line.
