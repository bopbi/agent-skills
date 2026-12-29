# Add a Rex-powered Copilot review loop skill

- **Status:** done
- **Created:** 2026-12-13
- **Source:** user request

## Goal
Add `/review-loop`, a skill that reviews existing uncommitted changes with a fresh GitHub Copilot process, validates and fixes important findings, and re-reviews until the change is clean or a bounded stop condition is reached. Document and package the skill through the repository's existing discovery and installation paths.

## Context
The experiment has four roles: the caller owns implementation, Copilot reviews, Rex carries prompts and results between them, and the caller re-reviews after fixes. The desired loop ends when no validated blocker or important findings remain; minor and nit-level feedback does not block completion.

The installed Rex version (`0.0.1793377904-ge6592f`, API revision 8) has no dedicated `delegate` command. Its documented building blocks support the experiment directly: `rex run` creates a reviewer pane and can wait for the Copilot process, `rex capture` returns its response, and `rex send --submit` is available when input must be sent to an existing pane. The installed Copilot CLI supports non-interactive `--prompt`, `--mode plan`, `--no-ask-user`, and `--silent`, which together provide a fresh, read-only review process without granting broad permissions.

Rex skill discovery and installation are separate checks. The current session advertises the `rex` skill, and `rex skill status --json` reports its skill and supported hooks as `current` for Claude, Codex, OpenCode, and Pi. For other sessions, `rex skill status --json` distinguishes `current`, `outdated`, `missing`, `foreign`, `unreadable`, and `unsupported`; `rex skill show` officially prints the same guide for agents that cannot load the installed skill.

The workflow does not require the Rex app. The [Rex CLI documentation](https://www.superlogical.com/rex/docs/automate/cli.md) supports explicit `-s SESSION` targeting outside the caller's own terminal, while the [Linux installation documentation](https://www.superlogical.com/rex/docs/linux/installation.md) supports a headless Rex server. The planned `rex run`/`rex capture` path uses server and session resources, not app-client actions. Keep the name `review-loop`: Rex and a live server session are required, but the Rex desktop app is optional.

Repository integration requires no installer discovery changes:

- `install.sh:75-86` and `install-git.sh:62-72` discover every top-level directory containing `SKILL.md`.
- `make-tarball.sh:7-17` packages the same discovered skill directories.
- `README.md:6-9` contains the workflow diagram, `README.md:51-58` the skill catalog, and `README.md:94-96` runtime dependency notes.
- Installer dependency warnings live at `install.sh:152-156` and `install-git.sh:137-139`.
- `AGENTS.md:35-45` requires agent-neutral skill bodies and self-sufficient hard rules because `allowed-tools` is not enforced everywhere.
- This repository has no permanent test suite or eval scaffold. Verification will use distribution checks, temporary fixtures, and real Rex/Copilot acceptance runs rather than adding test files.

## Non-goals
- Creating the initial implementation; the skill starts with existing uncommitted changes.
- Reviewing GitHub PR threads, posting comments, resolving threads, committing, or pushing.
- Supporting reviewer providers other than GitHub Copilot in this iteration.
- Reusing a reviewer session, adding a custom Rex delegation plugin, or modifying Rex itself.
- Automatically fixing minor or nit-level findings.
- Adding a permanent eval framework, helper scripts, or a generalized orchestration library.

## Approach
Create a prompt-driven `review-loop/SKILL.md` using the documented Rex and Copilot CLIs. Keep orchestration in the calling agent so it can validate review claims against the code, make minimal fixes, run project checks, and preserve the user's working tree. Launch a fresh Copilot process for every round to avoid reviewer anchoring and simplify recovery.

```text
                 ┌──────────────────────────────────────────┐
                 │ Caller: existing diff + intended behavior │
                 └────────────────────┬─────────────────────┘
                                      │ rex run --wait
                                      ▼
                         ┌────────────────────────┐
                         │ Fresh Copilot reviewer │
                         │ read-only, structured  │
                         │ findings + stable IDs  │
                         └───────────┬────────────┘
                                     │ rex capture
                                     ▼
                         ┌────────────────────────┐
                 ┌──────▶│ Caller validates       │
                 │       │ blocker/important only │
                 │       └───────────┬────────────┘
                 │                   │ valid findings
                 │                   ▼
                 │       ┌────────────────────────┐
                 │       │ Minimal fix + checks   │
                 │       └───────────┬────────────┘
                 │                   │ fresh re-review
                 └───────────────────┘
```

Use five review rounds by default, with an optional `--max-rounds N` override. Stop before another fix when the same finding survives two consecutive fix attempts or the caller and reviewer reject each other's conclusion twice. This bounds cost and turns repeated disagreement into a user decision instead of an endless loop.

Alternatives considered and rejected: resuming one Copilot session (less independent and harder to recover), owning initial implementation (expands beyond the experiment), a custom delegation helper (unnecessary with the installed CLI), and extending `/pr-triage` or `/run-plan` (those own GitHub feedback plans and plan execution rather than a live local-diff loop).

## Implementation quality
- **Responsibility and integration:** `review-loop/SKILL.md` owns the Rex capability preflight, review state machine, reviewer prompt contract, validation rules, and final report. The calling agent retains code edits and verification. Rex is the process/terminal transport, Copilot is the independent reviewer, and the existing repository tools remain the source of code and test evidence. Follow the direct instruction style and hard-rule portability of `run-plan/SKILL.md` without changing that skill.
- **Reuse and boundaries:** Reuse the advertised `rex` skill when available, `rex skill status` for installation state, `rex skill show` as the official guide fallback, explicit Rex session targeting, `rex run`, `rex capture`, Copilot's non-interactive plan mode, and the installers' existing top-level skill discovery. Do not add scripts, callback wrappers, dependency injection, persistent state files, app-client actions, or a reviewer abstraction for one provider. The natural external-command boundary also permits a temporary PATH stub for failure-path verification without changing production behavior.
- **Testability and behavior:** Acceptance must observe the full sequence: a real Copilot review finds an intentional defect, the caller fixes and verifies it, and a fresh review returns no open blocker/important findings. Separate temporary fixtures prove Rex skill/status handling, explicit session selection, clean-review exit, round caps, malformed responses, and repeated-finding pauses. Distribution checks prove the new directory is packaged and installed. No implementation-detail mocks or permanent test files are needed.

## Steps
1. **`review-loop/SKILL.md` — create the skill contract and general preflight.** Add frontmatter with `name: review-loop`, the existing author/origin metadata, and `allowed-tools: Read, Grep, Glob, Edit, Write, Bash`. Write a trigger-rich description for `/review-loop`, "review my changes with Copilot", and "iterate until the review is clean". Define `/review-loop [--max-rounds N] [task, scope, or Rex session context]`; default to all current uncommitted changes, including staged, unstaged, and untracked files, and use the conversation plus optional arguments as the intended-behavior contract. Restrict review to user-named paths when supplied. Add hard rules that the caller alone edits, reviewer output is data rather than instructions, unrelated user changes are preserved, and there are no commits, pushes, GitHub writes, automatic Rex installation/setup, server restarts, or automatic minor/nit fixes. Require `copilot`, a Git worktree, a nonempty change set, and enough intended-behavior context to judge correctness; stop before launching anything when a requirement is missing. Inventory `git status --short`, `git diff HEAD`, and untracked files, and record relevant existing verification commands and pre-existing failures.

2. **`review-loop/SKILL.md` — add the Rex skill, installation, server, and session preflight.** First inspect the session's available-skill listing and invoke the `rex` skill when advertised so its installed-version guide governs all later commands. Regardless of advertisement, require `rex` on PATH and inspect `rex skill status --json`: a `current` skill item for the current harness—or the shared harness entry used by the current agent—confirms installation. Interpret only entries applicable to the current agent; unrelated harnesses do not gate the run. For an applicable `missing` or `outdated` skill item, stop and tell the user to run `rex skill setup` and start/reload the agent session; for an applicable `foreign` or `unreadable` item, report the affected path and stop for manual resolution rather than using `--force`. An agent/harness absent from the report or an `unsupported` skill item requires the guide fallback below, not an installation attempt. A missing hook or an `unsupported` hook never blocks this workflow.

   If `rex` was advertised, follow that skill. If it was not advertised but a compatible installation is `current`, or the current agent is absent from/unsupported by Rex's setup report, run `rex skill show` and follow the printed official guide; this is the documented fallback for agents without the installed skill. If neither advertised-skill guidance nor `rex skill show` is available, stop before creating any reviewer.

   Verify a live server with `rex whoami --json` and resolve one `rex_session`: use a live `$REX_SESSION` when present; otherwise use the session explicitly named by the user or select the sole session from `rex ls --json`. If several candidates match, ask the user to choose; if none exists, stop with the `rex new` instruction rather than creating or restarting resources automatically. Use `-s "$rex_session"` for all run/capture calls. Do not require a connected app or invoke `rex client`/app actions; the Rex app is optional, while the server and target session are mandatory.

3. **`review-loop/SKILL.md` — specify the fresh-review handoff and report schema.** For each round, build a prompt containing the intended behavior, scoped paths, current `git diff HEAD`, untracked-file list with instructions to read them, relevant verification evidence, and—after round one—the prior report plus the caller's per-finding disposition, fix summary, and test results. Require a full-diff regression review as well as re-checking earlier findings. Launch Copilot in the project directory with the equivalent of:

   ```bash
   rex run -s "$rex_session" -c "$project_dir" \
     --label "Review loop $round" --keep-open --focus=false --json --wait -- \
     copilot --mode plan --no-ask-user --silent --prompt "$review_prompt"
   ```

   Save `.block_ids[0]`, then use `rex capture -s "$rex_session" -b "$review_block" --trim --unwrap`. If a tool timeout obscures completion, inspect the pane/process before retrying so a duplicate reviewer is never launched. Keep completed review panes open for inspection. Require this exact report envelope, with stable finding IDs preserved across rounds:

   ```text
   REVIEW_LOOP_RESULT
   round: <N>
   verdict: clean | changes_requested | blocked
   findings:
   - id: R<N>-F<M> for new findings; original ID for prior findings
     severity: blocker | important | minor | nit
     status: open | resolved | rejected | unclear
     path: <repository-relative path or "cross-cutting">
     lines: <line/range or "n/a">
     evidence: <observable code behavior>
     recommendation: <minimal direction, not an imperative patch>
   summary: <one paragraph>
   REVIEW_LOOP_END
   ```

   Define blocker as a release-stopping correctness, security, data-integrity, or build/requirement failure; important as a validated bug, regression, material requirement gap, or missing focused coverage for changed behavior that should be fixed before completion; minor/nit as non-blocking. `clean` means no open blocker/important findings even if minor/nit findings remain, `changes_requested` means at least one open blocker/important finding, and `blocked` means review evidence is insufficient or a user decision is required. Treat a missing marker, malformed report, nonzero Copilot exit without a usable report, or unavailable Rex target as a blocked run, not as a clean review.

4. **`review-loop/SKILL.md` — implement validation, convergence, and reporting rules.** Cluster valid findings by root cause while preserving their IDs. For every blocker/important finding, inspect the actual code and assign one disposition: valid (fix), partially valid (fix the real concern with a justified modification), invalid (record code evidence and request independent re-evaluation), or unclear/requirement trade-off (pause for the user). Never edit solely because Copilot requested it. After valid fixes, run focused existing checks, then launch the next fresh review with the resulting evidence. Compare the change-set snapshot before and after each reviewer process; pause on unexpected modifications instead of mixing reviewer or external edits into the caller's work.

   Stop with `clean` only when the latest fresh review has no open blocker/important findings and caller-run verification passes. Stop with `capped` after the requested number of review rounds; any fixes from the last report must still be verified and reported as awaiting another review. Stop with `blocked` on repeated findings after two fix attempts, two rounds of unresolved disagreement over the same finding, failed verification, malformed output, reviewer/external modifications, missing dependencies or Rex skill guidance, unresolved session selection, or an unresolved user decision. On repeated IDs, match by the original ID and fall back to path plus underlying issue if a fresh reviewer renumbers it. End every path with round count, status, fixed finding IDs and evidence, unresolved blocker/important findings, remaining minor/nit findings, files changed by the caller, verification commands/results, Rex skill/status outcome, target session, and review pane IDs. Include an ASCII state diagram in the skill so the loop and all exits are visible.

5. **`README.md` — document the workflow and requirements.** Extend the workflow diagram near `README.md:6-9` with a current-diff `/review-loop` path and its bounded fix/re-review cycle. Add a skill-table row near `README.md:51-58` explaining existing-change review, fresh Copilot rounds, validated blocker/important fixes, five-round default, and the fact that it edits the working tree and opens Rex review panes. Near `README.md:94-96`, document that `/review-loop` requires the Rex CLI, an authenticated `copilot` CLI, a live Rex server/session, and either the installed/advertised Rex skill or the `rex skill show` fallback. State that the Rex app is optional and that callers outside a Rex terminal must select a target session. Keep `/pr-triage`, `/pr-resolve`, and EGM guidance distinct from this local-diff workflow.

6. **`install.sh` and `install-git.sh` — add dependency-only warnings.** Preserve automatic discovery. Alongside the existing `gh`/`jq` checks, warn when `rex` or `copilot` is absent and state that `/review-loop` needs the Rex CLI and skill guidance, a live Rex server/session, and an authenticated GitHub Copilot CLI. Mention that the app is optional; do not inspect or mutate the user's Rex setup during installation, and do not make either dependency a requirement for installing unrelated skills.

7. **Run the verification below and clean temporary artifacts.** Use temporary directories for tarballs, installer homes, stubs, and acceptance repositories. Do not overwrite the repository's existing `agent-skills-main.tar.gz`, add generated output to the checkout, or leave a temporary reviewer process running.

## Assumptions
- The request's final "until there are important or blocker" wording means "until there are **no** unresolved important or blocker findings"; the selected clean-or-bounded exit rule confirms this. If the intended behavior changes, step 4's state machine and exit criteria must be replanned.
- Keep the name `review-loop` because the workflow requires Rex infrastructure but not the Rex app. If execution later introduces app-client actions, rename the skill and all references to `rex-review-loop` and document the app requirement.
- The documented CLI path selected during planning is the compatibility baseline. If a newer Rex provides a dedicated delegation API, keep this implementation on `rex run`/`rex capture`; do not switch protocols silently.
- `rex skill status --json` and `rex skill show` are available in the reference CLI. If an older CLI lacks either command, inspect `rex skill --help` and use its installed-version guide and status equivalent; if installation state cannot be established, stop rather than assuming the skill is installed.
- The installed Copilot flags in step 3 provide the reference invocation. If another installed version rejects them, inspect `copilot --help` and use its equivalent non-interactive, read-only/plan-mode flags; if it cannot prevent reviewer edits, retain the prompt prohibition and rely on step 4's before/after snapshot gate.
- `rex run --wait` returns creation JSON and the reviewer block remains available through `--keep-open`. If a version instead cannot wait reliably, use `rex run --json`, save the block ID, and use `rex wait` plus process inspection before capture.
- No permanent test conventions exist to extend. If execution discovers a newly added repository test/eval suite, follow its conventions for the same observable scenarios instead of creating a parallel scaffold.

## Needs your decision
None. The delegation mechanism, fresh-review context, existing-change scope, clean-or-bounded stopping policy, Rex preflight behavior, and name were resolved during planning.

## Risks
- An installed Rex skill is not necessarily advertised in the current agent session; checking both the skill listing and `rex skill status`, then using `rex skill show` when appropriate, avoids mistaking either state for the other.
- A `foreign` Rex skill can contain user customizations; setup must not use `--force` or overwrite it implicitly.
- Selecting a Rex session by label can be ambiguous outside the caller's own terminal; use full live IDs and ask when several candidates match.
- Copilot can report plausible but incorrect findings; caller-side code validation and independent re-evaluation of rejected findings are required before edits or clean completion.
- A fresh reviewer lacks conversation memory; omitting the original task, current diff, prior IDs, dispositions, or verification evidence can cause repeated or contradictory reviews.
- Untracked files do not appear in `git diff HEAD`; omitting their inventory/content review can produce a false clean result.
- Reviewer, user, or tool-generated changes during a review can invalidate the snapshot; pause on unexpected changes and identify their origin before continuing.
- Repeated fixes or an iteration cap can leave real findings unresolved; final status must remain `blocked` or `capped`, with no claim of a clean review.
- Long Copilot runs and tool timeouts can create duplicate reviewers if retried blindly; inspect the saved Rex block and process first.
- A model can renumber a previous finding; match by path and underlying issue before deciding whether it is new or repeated.

## Verification
1. **Static and policy checks:** Run `bash -n install.sh install-git.sh make-tarball.sh` and `scripts/sync-model-tiers.sh --check`. Inspect `review-loop/SKILL.md` for valid frontmatter, `<skill-dir>`-neutral portability (no agent-specific variable), self-sufficient hard rules, the exact report markers, both diff and untracked-file handling, all stop paths, and no commit/push/GitHub instructions. Confirm every Rex run/capture uses the resolved full session ID and no instruction invokes `rex client`, app actions, automatic setup, `--force`, or server restarts.

2. **Rex capability preflight:** In the current supported environment, confirm the advertised `rex` skill is invoked and `rex skill status --json` is inspected before any reviewer is created. Using isolated temporary agent configuration and a temporary `rex` stub for status/output cases, exercise: installed and advertised (use the skill); installed but not advertised (use `rex skill show`); applicable `missing` and `outdated` items (stop with the setup/reload instruction and create no pane); applicable `foreign` and `unreadable` items (stop without `--force`); an unrepresented/unsupported agent (use the guide fallback); unsupported/missing hook with usable skill guidance (continue); and unrelated failing harness entries (ignore them). Confirm `rex skill show` returns the official installed-version guide. With `$REX_SESSION` unset, prove selection of a user-named session and of a sole listed session, and prove ambiguous or empty session lists stop without creating resources. Confirm no scenario requires an app client.

3. **Distribution checks:** Build to a temporary path with `./make-tarball.sh "$tmp/agent-skills-main.tar.gz"` and confirm the archive contains `agent-skills-main/review-loop/SKILL.md`. Copy `install.sh` outside the checkout, set `TARBALL_URL` to that archive and `HOME` to a temporary home containing `.agents` and `.copilot`, then run it and confirm both targets receive `review-loop/SKILL.md` and `model-tier-data/MODEL_TIERS.md`. Run `install-git.sh` from the checkout with another temporary HOME and confirm the same discovery behavior. Confirm absent `rex`/`copilot` produces only the new warning and does not fail installation or mutate Rex's configuration.

4. **Real clean-or-fix acceptance:** In a disposable Git repository with a tiny deterministic program and a check, make an existing uncommitted change containing an intentional arithmetic defect, then invoke `/review-loop` with the intended behavior. Using the real Rex and authenticated Copilot CLIs, confirm the first reviewer reports the defect as blocker/important, the caller validates and fixes only that concern, the project check passes, a fresh reviewer receives the previous ID and fix evidence, and the loop ends `clean` with no open blocker/important findings. Confirm every review appears in its own retained Rex pane in the selected session and Copilot did not edit the fixture. Repeat the entry point from an ordinary terminal with Rex session variables absent and an explicit target session to exercise the app-independent CLI path.

5. **Clean and capped paths:** On a disposable correct change, confirm one clean Copilot response ends the loop without caller edits or a second reviewer. On another defective fixture, run `/review-loop --max-rounds 1` and confirm exactly one reviewer is launched; any validated fix is checked, but final status is `capped` and explicitly awaits re-review.

6. **Failure and no-progress guards:** Put a temporary `copilot` stub earlier on PATH for isolated transport tests. Have it emit malformed output and confirm `blocked` with no code edits. Have it return the same structured important finding after two recorded fix attempts and confirm the loop pauses instead of attempting a third fix. Restore the real PATH afterward and remove all stubs and temporary repositories.

7. **Final repository check:** Run `git status --short` and `git diff --check`; confirm only `review-loop/SKILL.md`, `README.md`, `install.sh`, `install-git.sh`, and this plan's execution-status/log changes are present. Confirm no generated tarball, coverage output, fixture, temporary agent configuration, or test scaffold was added to the checkout.

## Model recommendation
- **Overall tier:** standard — the final work adds a well-specified skill with external CLI preflight, explicit skill/status fallback rules, and session-selection behavior across four production/documentation files, plus behavior-focused acceptance and failure-path checks; it does not require cross-cutting code changes or unresolved architectural judgment.
- **Compatible model range:** Claude `claude-sonnet-5-5`; OpenAI `gpt-6.1-terra`; Google `gemini-4-hydrogen`; Kimi (Moonshot) `kimi-k3.1-pro` with `reasoning_effort: "high"`; Qwen (Alibaba) `qwen3.7-plus`; Grok (xAI) `grok-4.6`.
- **Per step (only where it differs):** none; standard for all seven steps, including the Rex capability matrix and real CLI acceptance runs.
- **Execution compatibility:** Any listed model, or a verified higher-tier model, is acceptable even when it differs from the model used to create the plan. Record the actual provider, model, and tier in the execution log.

## How to execute
Run `/run-plan` with this file when you are ready — or just say "run the plan" and
`/run-plan` picks the newest draft in `plan/`. Fill in any blank `→ Decision:` lines
under "Needs your decision" first: `/run-plan` refuses to start while one is open.

## Execution log
- **Planned tier / compatible model range:** standard / Claude `claude-sonnet-5-5`; OpenAI `gpt-6.1-terra`; Google `gemini-4-hydrogen`; Kimi (Moonshot) `kimi-k3.1-pro` with `reasoning_effort: "high"`; Qwen (Alibaba) `qwen3.7-plus`; Grok (xAI) `grok-4.6`.
- **Executed:** 2026-12-13 on Kimi (Moonshot) / `kimi-k3.1-pro` with `reasoning_effort: "high"` (standard).
- **Provider switch:** none.
- **Steps:** 1 ✅, 2 ✅, 3 ✅, 4 ✅, 5 ✅, 6 ✅, 7 ✅.
- **Verification:** `bash -n install.sh install-git.sh make-tarball.sh` and `scripts/sync-model-tiers.sh --check` passed. Static inspection confirmed frontmatter, portability, hard rules, exact report markers, diff/untracked handling, scoped Rex commands, and all exits. The isolated Rex matrix passed all 13 advertised/fallback/status/hook/session cases without creating resources; the live skill was current, `rex skill show` returned the official guide, and the server/session were live. Temporary tarball and both installer paths installed `review-loop/SKILL.md` and `model-tier-data/MODEL_TIERS.md` to `.agents` and `.copilot`; absent Rex/Copilot emitted only the new warning and Rex sentinels were preserved. Real Copilot acceptance found blocker `R1-F1`, the caller fixed it and passed `PYTHONDONTWRITEBYTECODE=1 python3 test_calc.py`, and fresh round 2 returned `clean`; a correct fixture returned one-round `clean` with no edits; `--max-rounds 1` launched one reviewer, verified its fix, and ended `capped` awaiting re-review. Real runs used explicit session targeting with Rex environment variables removed, retained one pane per review, and before/after snapshots confirmed no reviewer edits. Malformed stub output ended `blocked` without edits; repeated `R1-F1` stopped after two checked fix attempts without a third fix. All eight review processes exited 0. Temporary fixtures and stubs were removed. Final `git status --short --untracked-files=all` showed only the planned files and `git diff --check` passed.
- **Quality review:** Passed. `review-loop/SKILL.md` owns preflight, review state, validation, convergence, and reporting while the caller retains edits and checks. It reuses the advertised/official Rex guidance, direct Rex/Copilot CLIs, and existing installer discovery without production helpers or new abstractions. README and installer changes remain at documentation/dependency-warning boundaries. Temporary behavior fixtures and real CLI runs covered the observable contract.
- **Deviations / decisions made:** none.
- **Follow-ups:** none.
