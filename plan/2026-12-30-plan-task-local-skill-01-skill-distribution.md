# Add a local-model planning skill — Part 01: Skill and distribution

- **Status:** draft
- **Created:** 2026-12-30
- **Source:** user request and plan review feedback
- **Index:** [2026-12-30-plan-task-local-skill](2026-12-30-plan-task-local-skill.md)

## Goal

Create and document `/plan-task-local`, register its generated model-tier policy everywhere required, and prove local, git-clone, and tarball distribution with checks that fail when the new skill is absent.

## Context

Read the index first (`2026-12-30-plan-task-local-skill.md`). Part 00 must be done so this part forks the name-based `/plan-task`. This part changes only `plan-task-local/SKILL.md`, `plan-task/SKILL.md`, `scripts/sync-model-tiers.sh`, `AGENTS.md`, `MODEL_TIERS.md`, and `README.md`; its model-tier hand edit is limited to the consumer list outside the generated block.

## Implementation quality

- **Responsibility and integration:** The new skill owns local planning guidance and reuses `/run-plan`'s name-based preflight and legacy-ID compatibility from part 00. The existing synchronizer populates its policy block. `plan-task/SKILL.md` receives only a selection exclusion, while README explains the planner/executor distinction.
- **Reuse and boundaries:** Fork the current planner instead of introducing shared text machinery. Reuse existing installer entry points and test their actual acquisition modes in temporary directories.
- **Testability and behavior:** The generated local plan must expose the index-aware context budget and all six step fields. Separate exact archive-member checks must fail if either required file is missing, and the git installer test must clone a snapshot containing the uncommitted implementation.
- **Not applicable:** No runtime interface or dependency-injection seam is needed.

## Steps

1. **Create the sibling skill and disambiguate skill selection.**
   - `plan-task-local/SKILL.md` — fork the part 00 version of `plan-task/SKILL.md`, including its name-based recommendation templates and rules; set `name: plan-task-local` and describe requests for plans **to be executed by** a local coding model, including natural mentions of Qwen4 35B A3B, Muse Glimmer 1.5, limited context, or local execution. State explicitly that any capable model may write the plan and the target local model only executes it.
   - Preserve the write-only-`plan/` hard rules, no-staging behavior, decision handling, implementation-quality requirements, naming rules, model recalibration rules, and response format.
   - Base model recommendations on task complexity and canonical policy. Accept a user-supplied target model without enumerating installed, loaded, or provider-available models.
   - Accept an optional target model and usable context limit. Default to `generic local model` and `context unspecified; prefer small parts` when omitted.
   - Add the local splitting threshold and one-part-at-a-time execution strategy while retaining user confirmation before writing a multi-file plan set.
   - `plan-task/SKILL.md:1-4` — add one description sentence: `Use /plan-task-local instead when the plan is specifically intended for execution by a local coding model.` Do not refactor shared body text.
   - Keep both bodies agent-neutral and the new body below 500 lines.

2. **Define the local plan format in `plan-task-local/SKILL.md`.**
   - Add this section to both single-file and index/part templates, with part-level overrides when a part needs a different executor or read strategy:

     ```markdown
     ## Local execution profile
     - **Target model:** <model or generic local model>
     - **Usable context:** <known limit, or unspecified; prefer small parts>
     - **Context strategy:** Execute one part at a time. Budget for the loaded /run-plan skill, the index for a multi-file set, the current plan or part, ../model-tier-data/MODEL_TIERS.md, applicable AGENTS.md files, and files named by the current step. Read the index before the current part; do not load sibling parts or unrelated files.
     - **Autonomy:** Apply the stated changes and checks; make the smallest correct fix for a shifted line number when the symbol and code anchor still match, log the drift, and continue. Stop before implementation edits when the target symbol is removed or redesigned, another material premise mismatch occurs, or a design decision is unresolved.
     ```

   - Require every implementation step to provide:
     - **Read:** the minimal files needed for that step.
     - **Anchor:** `path:line`, symbol name, and a short code anchor when that reduces ambiguity.
     - **Change:** the concrete edit and observable result.
     - **Reuse / preserve:** existing helpers to use and behavior or files that must remain unchanged; state `none` when there is no reuse constraint.
     - **Verify:** an exact focused command or manual check with its expected result.
     - **On mismatch:** the conditional fallback for a known execution-time unknown; distinguish shifted-line continuation from material-symbol mismatch as in the profile.
   - Each part points to the index for shared context and decisions and contains only part-specific context and its read set. Do not repeat shared context in every part. The executor reads the index and current part, then ends with focused verification plus final verification inherited from the index.
   - Retain **Model recommendation** and the canonical generated block. Derive the recommendation from task complexity and canonical policy, emit compatible ranges as suggested model names, and use no model-inventory or availability commands. Add a **How to execute** sentence explaining that `/run-plan` matches current plans by name, accepts legacy IDs, and may ask the user to confirm continuation when the local model has no known tier.
   - Preserve **Implementation quality**, **Assumptions**, **Needs your decision**, **Risks**, **Verification**, and execution-log compatibility requirements. Avoid pasting whole source files into plans.

3. **Register generated-policy synchronization in all consumer inventories.**
   - Add `$repo_root/plan-task-local/SKILL.md` to `targets` beside `plan-task/SKILL.md` (`scripts/sync-model-tiers.sh:8-12`).
   - Add `plan-task-local/SKILL.md` to the managed-consumer list in `AGENTS.md:14-18`.
   - Add `plan-task-local/SKILL.md` to the synchronizer-managed consumer list in `MODEL_TIERS.md:16-20`, outside the generated block. The generated block already uses part 00's suggested-name format and is refreshed only through the synchronizer.
   - Run `scripts/sync-model-tiers.sh` to populate the new skill's marker-delimited policy; never hand-edit generated content.

4. **Document workflow selection in `README.md`.**
   - Add `/plan-task-local` near `/plan-task` in the workflow diagram (`README.md:6-16`) and add a skill-table row describing its local execution profile, structured steps, smaller parts, and identical `plan/` outputs (`README.md:49-58`).
   - Explain that `/plan-task` is the general default. `/plan-task-local` is for plans that a local model will execute with limited effective context or less reliable autonomous recovery; any capable planner can write those plans.
   - Document the existing `/run-plan` confirmation for an unclassified local model.

5. **Run all static and distribution checks in this part's Verification section.** Treat any failure as a failure of this part; do not substitute a local-checkout invocation for the real git-clone test.

## Assumptions

- Installer discovery needs no code change; if the new directory is not discovered, stop and report the premise mismatch instead of changing installer logic within this plan.
- Temporary snapshot commits in Verification are confined to `$tmp_dir/source`; the real checkout is never staged or committed.

## Needs your decision

None.

## Risks

- A copied template may omit index loading or repeat shared context; inspect both template forms explicitly.
- `grep -E` alternation can hide a missing archive member; use two independent `grep -Fx` checks under `set -euo pipefail`.
- A direct `install-git.sh` invocation silently uses the checkout; invoke through standard input from outside the source snapshot and verify output identifies `git repository` as its source.

## Verification

1. Run repository checks:

   ```bash
   set -euo pipefail
   scripts/sync-model-tiers.sh --check
   bash -n install.sh install-git.sh make-tarball.sh scripts/sync-model-tiers.sh
   test "$(wc -l < plan-task-local/SKILL.md)" -lt 500
   ! grep -n '\${CLAUDE_SKILL_DIR}' plan-task-local/SKILL.md
   ```

2. Inspect `plan-task-local/SKILL.md` and confirm:
   - Its frontmatter targets local **execution**, while `/plan-task` explicitly excludes that case.
   - Its hard rules and all `/run-plan`-required plan sections remain present.
   - Single-file and multi-file templates include **Local execution profile** and all six step fields.
   - The context budget includes `/run-plan`, the index, current plan/part, canonical policy, applicable `AGENTS.md`, and current-step files; parts point to shared index context instead of duplicating it.
   - Shifted-line and removed/redesigned-symbol outcomes are distinct.
   - The generated model-tier block has one marker pair and matches canonical policy.
   - Model recommendations use task complexity and canonical policy, compatible ranges use suggested model names, and there is no installed-model inventory or provider-availability preflight.

3. Run distribution checks from the repository root. This block uses independent exact archive checks and exercises a genuine git clone of a temporary committed snapshot:

   ```bash
   set -euo pipefail
   repo_root="$PWD"
   tmp_dir="$(mktemp -d)"
   trap 'cd "$repo_root"; rm -rf -- "$tmp_dir"' EXIT

   archive="$tmp_dir/agent-skills-main.tar.gz"
   "$repo_root/make-tarball.sh" "$archive"
   tar -tzf "$archive" | grep -Fx 'agent-skills-main/plan-task-local/SKILL.md'
   tar -tzf "$archive" | grep -Fx 'agent-skills-main/MODEL_TIERS.md'

   local_home="$tmp_dir/home-local"
   mkdir -p "$local_home/.agents"
   HOME="$local_home" "$repo_root/install.sh"
   test -f "$local_home/.agents/skills/plan-task-local/SKILL.md"
   test -f "$local_home/.agents/skills/model-tier-data/MODEL_TIERS.md"

   source_copy="$tmp_dir/source"
   mkdir -p "$source_copy"
   tar -cf - \
     --exclude='./.git' \
     --exclude='./plan' \
     --exclude='./agent-skills-main.tar.gz' \
     -C "$repo_root" . | tar -xf - -C "$source_copy"
   git -C "$source_copy" init -q
   git -C "$source_copy" config user.name 'Agent Skills Distribution Test'
   git -C "$source_copy" config user.email 'agent-skills-test@example.invalid'
   git -C "$source_copy" add .
   git -C "$source_copy" commit -q -m 'Temporary distribution test snapshot'

   git_home="$tmp_dir/home-git"
   mkdir -p "$git_home/.agents"
   (
     cd "$tmp_dir"
     HOME="$git_home" REPO_URL="file://$source_copy" \
       bash < "$repo_root/install-git.sh"
   )
   test -f "$git_home/.agents/skills/plan-task-local/SKILL.md"
   test -f "$git_home/.agents/skills/model-tier-data/MODEL_TIERS.md"

   archive_home="$tmp_dir/home-archive"
   mkdir -p "$archive_home/.agents"
   (
     cd "$tmp_dir"
     HOME="$archive_home" TARBALL_URL="file://$archive" \
       bash < "$repo_root/install.sh"
   )
   test -f "$archive_home/.agents/skills/plan-task-local/SKILL.md"
   test -f "$archive_home/.agents/skills/model-tier-data/MODEL_TIERS.md"
   ```

   Confirm the git installer output contains `Source` and `git repository`. The trap returns to `$repo_root` and removes only `$tmp_dir`.

4. Run `git status --short` and confirm the real checkout has no changes outside these eight intended implementation files across parts 00 and 01, plus this untracked plan set: `MODEL_TIERS.md`, `plan-task/SKILL.md`, `pr-triage/SKILL.md`, `README.md`, `run-plan/SKILL.md`, `plan-task-local/SKILL.md`, `scripts/sync-model-tiers.sh`, and `AGENTS.md`. Files from completed or committed parts need not appear, and shared files appear at most once. No temporary evaluation or installer artifacts may remain in the repository.

## Model recommendation

- **Overall tier:** standard — the prompt behavior and test design require judgment, but the files, reuse boundary, and verification commands are fully specified.
- **Compatible model range:** Claude Sonnet 5.5; OpenAI GPT-6.1 Terra; Google Gemini 4 Hydrogen; Kimi (Moonshot) Kimi K3.1 Pro with `reasoning_effort: "high"`; Qwen (Alibaba) Qwen3.7 Plus; Grok (xAI) Grok 4.6.
- **Execution compatibility:** Match a listed provider/suggested model name, use legacy exact-ID compatibility for older plans, or select a verified higher-tier model under canonical policy. No local or provider model-availability check is required. Record the actual provider, suggested model name, runtime ID when available, and tier in the execution log.

## How to execute

Run `/run-plan` with the index after part 00 is done, or name this part to run it standalone once that dependency is satisfied. Part 02 is a separate evaluation and has no open decision line.
