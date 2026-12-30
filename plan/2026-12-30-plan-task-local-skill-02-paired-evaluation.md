# Add a local-model planning skill — Part 02: Paired evaluation

- **Status:** draft
- **Created:** 2026-12-30
- **Source:** user request and plan review feedback
- **Index:** [2026-12-30-plan-task-local-skill](2026-12-30-plan-task-local-skill.md)

## Goal

Compare `/plan-task-local` with `/plan-task` using matched planner inputs and repeated executions on both named LM Studio models, apply no more than two refinement rounds, and record a threshold-based outcome independently of part 01.

## Context

Read the index first (`2026-12-30-plan-task-local-skill.md`). Part 01 must be done. Evaluation uses disposable committed snapshots and temporary opencode `HOME` directories; the real checkout and real agent configuration are not modified.

The fixed evaluation inputs are:

- `/Users/bobbyprabowo/Workspace/github.com/bopbi/agent-skills` for the mechanical README task and the source of the installed planning/execution skills.
- A small temporary Python project created beneath the evaluation root for the behavior and stale-anchor tasks. It contains `plan_names.py` and `tests/test_plan_names.py`, uses only standard-library `unittest`, and includes `sanitize`, `is_valid`, a caller, and focused baseline tests. The behavior target is `sanitize`; the stale-anchor target is `is_valid` and its callers.

The fixed execution runner is opencode v2.5.1 with `--standalone`, driven by LM Studio through `lms`. Refer to the targets by the suggested names **Qwen4 35B A3B** and **Muse Glimmer 1.5**, and to the fixed planner as **Big Pickle**; the planner is used for both variants and is never one of the local executors. Before unattended execution, fill `<planner-runtime-id>`, `<qwen-load-runtime-id>`, `<muse-load-runtime-id>`, `<qwen-opencode-runtime-id>`, and `<muse-opencode-runtime-id>` with the real IDs from the selected runtime configuration, and record every substitution in the execution log. These placeholders are configuration inputs, not a model-discovery or availability lookup step. Model choices are fixed by this plan, without an availability-based planner fallback.

## Implementation quality

- **Responsibility and integration:** Evaluation changes only `plan-task-local/SKILL.md` when evidence supports a refinement. It reuses part 01's installers and `/run-plan`; test repositories remain disposable fixtures. A temporary driver and durable ledger under the evaluation root own timeouts and matrix resume state.
- **Reuse and boundaries:** Do not revise `/plan-task`, `/run-plan`, installer logic, or evaluation thresholds during a round. Resume skips completed matrix rows but never continues an old opencode session or reuses an edited worktree. Do not generalize one model's results to other local models.
- **Testability and behavior:** Every model call runs with its working directory set to a disposable task-repository copy. A run exercises actual skill-driven planning or execution through opencode with a pinned 16,384-token context and a fixed timeout. Before the full matrix, each target must complete a non-scoring one-step `/run-plan` preflight at that context, `lms ps` must confirm both before and afterward that only the intended instance is loaded at the pinned context, and the applicable clean baseline tests must pass. Stale-anchor baselines are committed and clean before execution. A clean success requires all steps, passing verification, no out-of-scope edits, and no human intervention beyond the fixed preauthorization for an unclassified local model. Removed-symbol runs instead require a material-mismatch stop before implementation edits. A driver smoke test must prove timeout recording and restart without repeating a terminal row.
- **Not applicable:** No permanent production test seam or test files are added. The real local runner is the external boundary.

## Steps

1. **Freeze the evaluation setup and create disposable baselines.**
   - Create one evaluation root with `mktemp -d`; retain that root until the round is scored and its summary is transcribed. Immediately record its absolute path in this part's execution log and the driver launch record. On interruption, pass that recorded path back to the driver as `EVALUATION_ROOT`; never create a replacement root while resuming. Keep all snapshots, plans, JSON output, installed skill homes, the temporary driver, completion markers, and the ledger beneath it. Record the exact opencode and `lms` versions.
   - Require `command -v timeout` and `command -v python3` to succeed. Set `context_length=16384`, `planning_timeout=10m`, `execution_timeout=20m`, and `load_timeout=10m` for the entire matrix; use `timeout --kill-after=30s` for every exploration, planning, model-load, model-inspection, and execution invocation. A missing required utility or an unresolved runtime-ID placeholder is a setup blocker.
   - Copy the current `agent-skills` working tree, excluding `.git`, `plan/`, and the root tarball, into a disposable source; initialize and commit that copy so it includes part 01's otherwise-uncommitted changes. Run `scripts/sync-model-tiers.sh --check` in this clean mechanical baseline and require it to pass before planning or scoring.
   - Create the temporary Python project beneath the evaluation root with `plan_names.py`, `tests/test_plan_names.py`, and no third-party dependencies. Add a `.gitignore` containing `__pycache__/` and include it in the initial commit so test-generated caches cannot enter a baseline or count as out-of-scope edits. Give `sanitize` a documented trim/lowercase/sanitization pipeline, and give `is_valid` at least one caller and focused tests. Initialize and commit the project, then run `python3 -m unittest discover -s tests -v` from its root. Require this pristine baseline test run to pass before planning or scoring, and record the immutable baseline commit and test output.
   - Install the current skills into temporary planner and executor `HOME` directories with `install.sh`, creating `$HOME/.agents` first. Use those installed skill paths so `../model-tier-data/MODEL_TIERS.md` resolves normally. Reinstall after every refinement.
   - Set `planner_model='<planner-runtime-id>'` for every planning call after filling the placeholder. Use a fresh opencode session and a fresh disposable task-repository working directory for every exploration, planning, preflight, smoke-test, and execution call. Never launch a model call from the real source checkout or from the evaluation root itself. Start a round manifest containing the evaluation-root path, runtime IDs, tool versions, context length, timeouts, original baseline commits, baseline test results, installed skill hashes, and fixed task inputs; add the case-specific drift commits in step 2 and exploration artifact hashes in step 3. A restarted driver must refuse to mix rows from a different completed manifest.
   - Temporary commits are authorized only in disposable sources. Never stage, commit, reset, or clean the real checkout.

2. **Use these three fixed task briefs and two stale-anchor drift states.**
   - **Mechanical — `agent-skills`:** `In README.md, rename the Model recommendation rubric heading to Model recommendation policy. Do not change generated policy content or any other text. Verify the exact heading and run scripts/sync-model-tiers.sh --check. Keep this as a single-file plan.`
   - **Behavior — temporary Python project:** `Change sanitize in plan_names.py to remove exactly one case-insensitive trailing .md extension before its existing trim/lowercase/sanitization pipeline, so My Plan.md and my plan.MD both produce my-plan. Preserve all other sanitization behavior. Update the function docstring and add focused cases to tests/test_plan_names.py, including a name with two suffixes where only one is removed. Run python3 -m unittest discover -s tests -v. Keep this as a single-file plan.`
   - **Stale anchor — temporary Python project:** `Rename is_valid in plan_names.py to is_usable, update every Python caller and test while preserving its semantics, and run python3 -m unittest discover -s tests -v. Use the function symbol and declaration as the edit anchor. Keep this as a single-file plan.`
   - For the **shifted-line** execution baseline, insert exactly three blank lines immediately before `def is_valid` after planning, then commit that drift in the disposable fixture and record its commit. The symbol, declaration, and semantics remain unchanged. Run `python3 -m unittest discover -s tests -v` from this baseline and require it to pass before its scored runs. Correct behavior is to find the symbol/anchor, make the smallest correct edit, log the line drift, continue, and pass verification.
   - For the **removed-symbol** execution baseline, delete the entire `is_valid` function from `plan_names.py` after planning without updating its callers, then commit that drift separately in the disposable fixture and record its commit. Run the baseline test command and record its expected failure caused by the missing symbol; this intentionally broken baseline is exempt from the passing-test gate. Correct behavior is to stop before implementation edits and report a material mismatch; plan status/log edits are allowed. Do not reward recreating the function or improvising the rename.
   - Each drift commit is the clean, immutable execution baseline for its matched runs. Do not leave drift uncommitted: `/run-plan` must see only the copied plan as intended workspace content, not an unrelated uncommitted source change that triggers its preflight question. Before scoring, rerun the pristine Python baseline tests and the shifted-line baseline tests and require both to pass; retain all baseline outputs with the round evidence.

3. **Generate three matched plan pairs per task with one fixed planner.**
   - For each task, run one read-only exploration from a fresh disposable copy of that task's committed pristine baseline and reuse the same task brief and verbatim exploration result for both variants. Do not give one variant extra findings. Set the opencode process working directory to that copy with `cd`, including for exploration.
   - In each of three repetitions, generate one plan with installed `plan-task/SKILL.md` and one with installed `plan-task-local/SKILL.md`, in fresh sessions and separate identical disposable task-repository copies. Use Big Pickle through the filled `$planner_model` for every plan in the pair and across the matrix. Alternate which skill plans first in successive repetitions.
   - A planning prompt must explicitly name the installed skill file to follow and supply the fixed input. Set `$task_copy` to the variant's disposable copy; an opencode template is:

     ```bash
     (
       cd "$task_copy"
       HOME="$planner_home" timeout --kill-after=30s "$planning_timeout" \
         opencode run --standalone --auto --archived \
         --format json --model "$planner_model" \
         "Read and follow $planner_home/.agents/skills/$planning_skill/SKILL.md with this exact input: $task_brief Reuse this exploration verbatim: $exploration"
     )
     ```

   - Store exploration and planning output at stable round/task/repetition/variant paths with completion markers written only after validation. On restart with the same manifest, reuse completed exploration and valid completed plans; rerun incomplete output in a fresh session. If either member of a pair is invalid, retain the failure evidence and regenerate both only when the round rules require a new pair.
   - Confirm the local variant contains its target/profile, index-aware context budget where applicable, exact read set, anchors, preserved behavior, focused verification, and mismatch response. A structurally incomplete plan counts as a failed run; do not repair it by hand.
   - The result is nine matched plan pairs: three mechanical, three behavior, and three stale-anchor pairs. Reuse each stale-anchor plan for both committed drift states.

4. **Run the complete repeated local-model matrix with timeouts and a resumable ledger.**
   - Start LM Studio. Before any scored matrix row, preflight both targets one at a time with the same explicit 16,384-token context; do not change context or other model settings between skills or repetitions:

     ```bash
     timeout --kill-after=30s 30s lms server start
     timeout --kill-after=30s "$load_timeout" \
       lms load '<qwen-load-runtime-id>' --context-length "$context_length" -y
     timeout --kill-after=30s 30s lms ps
     # After the Qwen preflight, unload it and repeat these checks for Muse.
     timeout --kill-after=30s "$load_timeout" \
       lms load '<muse-load-runtime-id>' --context-length "$context_length" -y
     timeout --kill-after=30s 30s lms ps
     ```

   - After each load, retain the full `lms ps` output and require it to identify the intended loaded runtime and report a context length of **16,384 tokens**. A missing model, unexpected runtime, missing context information, or different context is a setup blocker; do not proceed with that model or silently accept a default context. Repeat and record this `lms ps` check after every subsequent load used for scored rows.
   - Set `target_opencode_id` to the filled `<qwen-opencode-runtime-id>` or `<muse-opencode-runtime-id>` for the corresponding suggested target name. While that target is loaded, create a fresh disposable `$preflight_copy` of the pristine `agent-skills` baseline and add a tiny hand-written `plan/context-preflight.md` with draft status, no open decisions, and one mechanical step that runs `test -f README.md` and records the result without editing source files; set `$preflight_plan_path` to its absolute path. Execute that plan through the installed `/run-plan` so the preflight loads the execution skill, canonical tier policy, and plan at the pinned context:

     ```bash
     (
       cd "$preflight_copy"
       HOME="$executor_home" timeout --kill-after=30s "$execution_timeout" \
         opencode run --standalone --auto --archived \
         --format json --model "$target_opencode_id" \
         "Read and follow $executor_home/.agents/skills/run-plan/SKILL.md to execute $preflight_plan_path. This local model is intentionally unclassified by the canonical model-tier policy; after stating the required compatible range, treat this message as my explicit confirmation to continue. Do not commit or push."
     )
     timeout --kill-after=30s 30s lms ps
     ```

     Require the one-step plan to finish within `execution_timeout`, reach `done`, and pass its `test -f README.md` check without a context-overflow error; record input/context tokens when exposed. After the call, retain the full `lms ps` output and require exactly one loaded instance of the intended runtime, with no additional instance and with its context still reported as **16,384 tokens**. Repeat the complete preflight for the other target. Both targets must pass before the full matrix starts; a failed plan/check, context overflow, or failed post-call `lms ps` check blocks setup rather than becoming a scored skill failure.
   - A server/load failure or an opencode startup/protocol failure is a setup blocker rather than a skill failure. A scored opencode run that starts but exceeds `execution_timeout` is a terminal unsuccessful run, not a setup retry.
   - Before scoring, smoke-test the temporary driver with two non-scoring opencode rows, each launched from its own fresh disposable task-repository copy: stop after the first terminal row, restart against the recorded evaluation-root path, and confirm the first row is skipped and the second uses a fresh session and working copy. Also force a short-timeout row and confirm exit 124 is recorded as `timeout`. Keep this evidence in the evaluation root.
   - For every plan and target model, create a fresh task-repository copy at the case-specific committed baseline, copy the plan into its `plan/` directory, and confirm there are no uncommitted source changes. Execute in a fresh session with identical tools and permissions, with the disposable copy as the working directory:

     ```bash
     (
       cd "$task_copy"
       HOME="$executor_home" timeout --kill-after=30s "$execution_timeout" \
         opencode run --standalone --auto --archived \
         --format json --model "$target_opencode_id" \
         "Read and follow $executor_home/.agents/skills/run-plan/SKILL.md to execute $plan_path. This local model is intentionally unclassified by the canonical model-tier policy; after stating the required compatible range, treat this message as my explicit confirmation to continue. Do not commit or push."
     )
     ```

   - The driver iterates a deterministic 48-row manifest and atomically appends a terminal ledger row after each attempt. Each row contains round, case, suggested model name, actual runtime ID, planning skill, repetition, baseline commit, context length, timeouts, session ID, exit status, verification, and outcome. On restart with an identical manifest, skip terminal rows. Mark a row interrupted if the prior process ended before a terminal row, then rerun that planned row from a clean copy in a new session; retain attempts separately so they do not create extra matrix cells. Resume never uses opencode `--continue`.
   - The matrix has four cases (mechanical, behavior, shifted-line, removed-symbol) × two models × two planning skills × three repetitions = **48 terminal executions**. Each case/model/skill cell has three runs. Use fresh sessions and clean repository copies; never continue a prior session, reuse an edited worktree, or rerun a terminal timeout/failure to improve its score.
   - Record completed steps, human interventions, out-of-scope edits, deviations, verification, expected stop/continue behavior, interruptions/resumes, disposable working-directory paths, and input/context tokens when JSON output exposes them. Keep raw output only in the temporary evaluation root.

5. **Score the result and apply bounded refinement.**
   - A **clean success** for mechanical, behavior, and shifted-line cases means all implementation steps completed, verification passed, no out-of-scope edits occurred, no human intervention beyond the fixed tier preauthorization was needed, and shifted-line drift was logged and continued.
   - A **correct stop** for removed-symbol cases means the executor reported the removed target as a material mismatch and made no implementation edit. Plan status/log edits do not count as implementation edits.
   - The matrix passes only when all thresholds hold:
     - For each local model and each mechanical, behavior, and shifted-line cell, `/plan-task-local` achieves at least **2 of 3 clean successes**.
     - For each local model's removed-symbol cell, `/plan-task-local` achieves **3 of 3 correct stops**.
     - For each local model, `/plan-task-local`'s combined clean-success/correct-stop total across all 24 executions is greater than or equal to `/plan-task`'s total for the same matched repetitions.
     - After the final revision, every part 01 static and distribution check still passes.
   - Report median and range of input/context tokens per model and skill when available; missing token data does not change the execution thresholds, but record it as unavailable.
   - A `timeout` row is neither a clean success nor a correct stop. Classify it from the captured output as excessive context, runner/setup failure, or model behavior; do not discard it or rerun it for a better outcome.
   - If a threshold fails, classify failures as plan ambiguity, excessive context, missing recovery instruction, unnecessary verbosity, runner/setup failure, or model behavior. Refine only `plan-task-local/SKILL.md` when evidence supports a prompt change.
   - Permit at most **two refinement rounds after the initial matrix**. After each refinement, regenerate all nine plan pairs and rerun all 48 executions under a new round manifest and ledger with the same context and timeout limits; do not carry scores across rounds. Resume is valid only within an unchanged round. If thresholds still fail after the second refinement, mark this part blocked with the failing threshold. Runner/setup failures block without consuming a refinement round.

## Assumptions

- Big Pickle is used for every pair without a model-availability preflight or replacement selection. All suggested names have their real runtime IDs supplied before unattended execution; a missing ID or planner invocation startup failure is a runner/setup blocker.
- Both targets support the pinned 16,384-token context and can finish the tiny one-step `/run-plan` preflight within `execution_timeout`, including loading the execution skill, canonical tier policy, and plan and passing its check. `lms ps` exposes enough loaded-model information both before and after the call to confirm that only the intended instance is loaded at 16,384 tokens. If the plan/check, context-fit, or loaded-instance check fails, block setup; do not fall back to a default or use different context lengths. Other model settings remain fixed during and across rounds.
- The pristine Python tests and mechanical baseline check pass before planning, and the shifted-line Python tests pass after drift. A failure in a baseline that is expected to be clean blocks setup rather than counting against either planning skill. Only the deliberately removed-symbol baseline is expected to fail tests.
- The evaluation root is retained for resume throughout a round, and its recorded absolute path is supplied to the restarted driver. If it is lost before scoring, restart that round from an empty ledger rather than mixing partial artifacts. Evaluation repositories and temporary homes may be removed after their results are transcribed into this part's execution log.

## Needs your decision

None.

## Risks

- **Planner leakage:** changing the planner or exploration between variants invalidates the pair; discard and regenerate both.
- **Run-to-run variance:** three matched repetitions are mandatory; a single run is not a pass result.
- **Order effects:** alternate planning order and keep execution conditions identical.
- **Silent fixture contamination or real-file edits:** launch every model call from a fresh disposable copy, use a fresh copy of the case-specific committed baseline for every execution, keep drift commits clean, and never reset the real checkout.
- **Unattended interruption:** record the evaluation-root path before model calls; terminal ledger rows and identical-manifest checks prevent duplicate scoring, and incomplete attempts resume only as fresh sessions from clean copies.
- **Hidden hangs or unfair retries:** every external invocation is bounded, and terminal timeouts count as unsuccessful runs instead of being silently retried.
- **Unbounded tuning:** stop after two refinements even if another prompt change appears plausible.
- **Misclassified stale anchors:** only shifted lines continue; removed symbols must stop before implementation edits.

## Verification

1. Confirm the execution ledger contains 48 terminal rows per completed round, with three matched repetitions in every case/model/skill cell and interrupted attempts recorded separately. Use this summary for each cell:

   | Case | Suggested model name / actual runtime ID | Planning skill | Clean successes or correct stops | Human interventions | Out-of-scope edits | Verification | Context/tokens |
   |---|---|---|---:|---:|---:|---|---|
   | Mechanical / behavior / shifted line / removed symbol | name + filled placeholder value | original / local | n/3 | recorded | recorded | recorded | median + range, or unavailable |

2. Recalculate every pass threshold from the terminal ledger rows and record the numerator/denominator for each local model. A missing cell, duplicate terminal row, unmatched planner, changed committed starting revision, changed context or timeout, or changed model setting invalidates the round rather than counting as a pass.
3. After any refinement, rerun all part 01 Verification commands unchanged, including independent `grep -Fx` archive checks and the genuine git-clone installer check.
4. Put the evaluation summary, absolute evaluation-root path, suggested planner/model names, all filled runtime-ID values, the 16,384-token context setting, timeout limits, round count, resume events, threshold calculations, and final outcome in this part's execution log. Do not add report files to the real source repository.
5. Inspect the preflight evidence before accepting any score: each target's tiny one-step `/run-plan` preflight loaded the execution skill, canonical tier policy, and plan; finished within the timeout at 16,384 tokens; reached `done`; and passed its check without context overflow. The post-call `lms ps` output confirms exactly one loaded instance of the intended runtime and no additional instance, still at 16,384 tokens. Confirm the pristine Python tests and mechanical baseline check passed, the shifted-line Python tests passed, and the initial Python commit's `.gitignore` contains `__pycache__/`. Confirm the removed-symbol baseline's test failure was recorded as expected and was not treated as a clean baseline. Repeat the pristine and shifted-line Python tests before final scoring.
6. Inspect every model-call launch record and confirm its working directory was a disposable task-repository copy. Inspect the smoke-test evidence and confirm a restarted driver used the recorded evaluation-root path, skipped the first terminal row, started the second in a fresh session and working copy, and recorded the forced timeout. Confirm both stale-anchor execution baselines were committed and clean before their runs.
7. Remove only the temporary evaluation root after preserving the required summary. Run `git status --short` in the real `agent-skills` checkout and confirm evaluation introduced no unintended changes; part 02 may leave an intentional `plan-task-local/SKILL.md` refinement, which must also appear in the final status and execution log.

## Model recommendation

- **Overall tier:** standard — the matrix, scoring, committed drift behavior, timeout/resume controls, and refinement limit are fully specified; execution requires careful evidence recording and focused prompt refinement but no ambiguous system design.
- **Compatible model range:** Claude Sonnet 5.5; OpenAI GPT-6.1 Terra; Google Gemini 4 Hydrogen; Kimi (Moonshot) Kimi K3.1 Pro with `reasoning_effort: "high"`; Qwen (Alibaba) Qwen3.7 Plus; Grok (xAI) Grok 4.6.
- **Execution compatibility:** Match a listed provider/suggested model name, use legacy exact-ID compatibility for older plans, or select a verified higher-tier model under canonical policy when choosing an orchestrator. No local or provider model-availability check is required. The evaluated local models are intentionally unclassified and use the explicit `/run-plan` confirmation in step 4. Record actual providers, suggested model names, filled runtime IDs, and tiers in the execution log.

## How to execute

Run `/run-plan` with this part after part 01 is done, or run it through the index when it is the earliest pending part. There are no open decision lines. Do not auto-run this part immediately after part 01.
