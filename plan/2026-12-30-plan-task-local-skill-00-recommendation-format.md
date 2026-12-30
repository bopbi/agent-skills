# Add a local-model planning skill — Part 00: Recommendation format

- **Status:** draft
- **Created:** 2026-12-30
- **Source:** user request and plan review feedback
- **Index:** [2026-12-30-plan-task-local-skill](2026-12-30-plan-task-local-skill.md)

## Goal

Change model recommendations from exact provider IDs to suggested model names, synchronize every generated consumer, and make `/run-plan` compare current recommendations by model name while retaining compatibility with legacy plans that contain exact IDs.

## Context

Read the index first (`2026-12-30-plan-task-local-skill.md`). `MODEL_TIERS.md:47-58` currently puts exact IDs in the generated table and tells planners to verify availability before relying on an ID. The same generated block appears in `plan-task/SKILL.md`, `pr-triage/SKILL.md`, and `README.md`; `scripts/sync-model-tiers.sh` owns that replication. The planning skills also have hand-written template and rule wording around those blocks.

`AGENTS.md:9-18` requires reviewing `run-plan/SKILL.md` when the compatible-model-range format changes. Its model-tier preflight (`run-plan/SKILL.md:24`) currently refers generally to listed models and needs explicit name-based matching plus legacy-ID handling. This part must be done before part 01 forks `/plan-task`.

## Implementation quality

- **Responsibility and integration:** `MODEL_TIERS.md` remains the sole source for tier mappings and recommendation-format policy. The existing synchronizer owns generated blocks; `/plan-task` and `/pr-triage` own their plan templates; `/run-plan` owns execution-time tier comparison.
- **Reuse and boundaries:** Reuse the existing marker-delimited synchronization and higher-tier fallback. Do not add a model registry, alias resolver, provider API, inventory command, or availability preflight. Provider coverage, tier meanings, tier assignments, and reasoning-effort qualifiers remain as currently specified.
- **Testability and behavior:** Generated consumers must be byte-synchronized. Focused preflight scenarios must cover a current name-based range, a legacy exact-ID range, a verified higher-tier model, and an unclassified model. Name and legacy-ID matches proceed; an unclassified model retains the existing confirmation gate.
- **Not applicable:** This changes prompt and policy behavior, not a production runtime interface. The repository has no permanent test framework for these skills, so verification uses the real synchronizer and temporary preflight fixtures without adding test scaffolding.

## Steps

1. **Change the canonical table and recency wording to suggested model names.**
   - In the generated table in `MODEL_TIERS.md:47-52`, replace exact IDs with these names, preserving each provider column, tier row, parenthetical note, and reasoning-effort qualifier:

     | Current exact ID | Suggested model name |
     |---|---|
     | `claude-haiku-5-5` | Claude Haiku 5.5 |
     | `gpt-6-luna` | GPT-6 Luna |
     | `gemini-3.5-flash-lite` | Gemini 3.5 Flash Lite |
     | `kimi-k3.1-pro` | Kimi K3.1 Pro |
     | `qwen3.8-flash` | Qwen3.8 Flash |
     | `grok-build-0.1` | Grok Build 0.1 |
     | `claude-sonnet-5-5` | Claude Sonnet 5.5 |
     | `gpt-6.1-terra` | GPT-6.1 Terra |
     | `gemini-4-hydrogen` | Gemini 4 Hydrogen |
     | `qwen3.7-plus` | Qwen3.7 Plus |
     | `grok-4.6` | Grok 4.6 |
     | `claude-opus-5-5` | Claude Opus 5.5 |
     | `gpt-6.2-sol` | GPT-6.2 Sol |
     | `gemini-4-neon` | Gemini 4 Neon |
     | `qwen4-max` | Qwen4 Max |
     | `grok-4.7` | Grok 4.7 |
     | `claude-fable-5-2` | Claude Fable 5.2 |
     | `gpt-6.3-astra` | GPT-6.3 Astra |
     | `gemini-4-carbon` | Gemini 4 Carbon |

   - Replace `Model IDs are current as of ... verify current availability before relying on an exact ID.` with: `Model names are current as of **December 2026**. Recommendations identify suggested models by name; exact provider IDs are runtime configuration. Fill command placeholders with the applicable runtime ID and record the ID used in the execution log.` Keep the following default-tier guidance unchanged.
   - Change the hand-written references to model IDs and model-ID recency at `MODEL_TIERS.md:3-5` and `MODEL_TIERS.md:22-24` to model names and model-name recency. Historical exact IDs in the research basis and source links may remain as evidence.

2. **Update hand-written planning wording, then synchronize generated blocks.**
   - In both `plan-task/SKILL.md` and `pr-triage/SKILL.md`, update every single-file, index, part, and cluster template that says `provider/model entry` or `Any listed model` so it emits suggested model names and describes execution compatibility by provider and suggested model name. Rename the `Tier → model mapping` headings to `Tier → model-name mapping` and make the accompanying rules name-based.
   - Preserve the requirements to emit every provider at the selected tier, recalibrate recommendations after plan changes, allow verified higher-tier models, and record actual execution details. State that an exact runtime ID may be recorded alongside the suggested name but is not required in a newly written compatible range.
   - In `README.md:54-57`, change the hand-written `provider/model range` descriptions to `provider/model-name range`.
   - Run `scripts/sync-model-tiers.sh` to update the generated blocks in `plan-task/SKILL.md`, `pr-triage/SKILL.md`, and `README.md`. Do not hand-edit marker-delimited consumer content.

3. **Make `/run-plan` name-compatible and legacy-compatible.**
   - Revise the model-tier preflight at `run-plan/SKILL.md:24` to identify the current provider, suggested model name, exact runtime ID when available, and tier. For current plans, compare the provider and suggested model name with the compatible range; do not require an exact provider ID to appear in the plan.
   - Accept a legacy plan whose range contains exact IDs by recognizing the current runtime ID as the legacy form of a suggested model at the applicable tier. Keep the existing higher-tier acceptance and unknown/lower-tier confirmation behavior. If neither the suggested name nor a legacy ID establishes the tier, treat the model as unclassified.
   - Do not add installed-model enumeration, provider-availability checks, or an ID lookup step. Update the execution-log instructions so the executor records the suggested model name and the exact runtime ID used when available.

4. **Run this part's Verification section.** Confirm both the generated synchronization and the four preflight scenarios before marking the part done.

## Assumptions

- Suggested names are presentation and matching labels, while exact IDs remain execution configuration. If a provider exposes only an exact ID at runtime, `/run-plan` uses its legacy-ID compatibility path and records that ID.
- The current `scripts/sync-model-tiers.sh --check` passes before this part starts. If it reports unrelated pre-existing drift, stop and report it rather than overwriting unrelated content.

## Needs your decision

None.

## Risks

- **Provider coverage drift:** replacing table cells must not add, remove, or move a provider or tier assignment.
- **Generated/manual divergence:** run the synchronizer only after canonical and hand-written edits, then inspect both generated and surrounding wording.
- **Breaking old plans:** the legacy-ID scenario is mandatory; name-only matching without it fails this part.
- **Accidental availability gate:** neither planning nor execution may require model enumeration or provider availability lookup.

## Verification

1. Run:

   ```bash
   set -euo pipefail
   scripts/sync-model-tiers.sh --check
   bash -n install.sh install-git.sh make-tarball.sh scripts/sync-model-tiers.sh
   ! grep -n 'verify current availability before relying on an exact ID' \
     MODEL_TIERS.md plan-task/SKILL.md pr-triage/SKILL.md README.md
   ```

2. Inspect the canonical generated block and all three consumers. Confirm every standard-row entry is a suggested name: Claude Sonnet 5.5, GPT-6.1 Terra, Gemini 4 Hydrogen, Kimi K3.1 Pro with high reasoning effort, Qwen3.7 Plus, and Grok 4.6. Confirm the small, large, and frontier rows use the step 1 names with unchanged qualifiers and notes.
3. Inspect `/plan-task` and `/pr-triage` single-file and multi-file templates plus their recommendation rules. Confirm they require all provider/name entries, allow higher-tier execution, and do not require exact IDs or availability checks in new plans.
4. Exercise or manually trace `/run-plan`'s preflight against temporary fixtures for all four cases, stopping before implementation edits:
   - A current range lists Claude Sonnet 5.5 and the runtime reports that name, with or without an exact ID: accept by name.
   - A legacy range lists `claude-sonnet-5-5` and that is the current runtime ID: accept through legacy compatibility.
   - The current model is verified above the plan's required tier: accept through the existing higher-tier rule.
   - Neither name nor legacy ID establishes the current model's tier: show the required range and retain the explicit continuation/switch prompt.
5. Run distribution checks from the repository root. Exercise all three acquisition modes in temporary directories and confirm each installs the files changed by this part:

   ```bash
   set -euo pipefail
   repo_root="$PWD"
   tmp_dir="$(mktemp -d)"
   trap 'cd "$repo_root"; rm -rf -- "$tmp_dir"' EXIT

   assert_installed_files() {
     skills_root="$1"
     test -f "$skills_root/plan-task/SKILL.md"
     test -f "$skills_root/pr-triage/SKILL.md"
     test -f "$skills_root/run-plan/SKILL.md"
     test -f "$skills_root/model-tier-data/MODEL_TIERS.md"
   }

   archive="$tmp_dir/agent-skills-main.tar.gz"
   "$repo_root/make-tarball.sh" "$archive"
   tar -tzf "$archive" | grep -Fx 'agent-skills-main/plan-task/SKILL.md'
   tar -tzf "$archive" | grep -Fx 'agent-skills-main/pr-triage/SKILL.md'
   tar -tzf "$archive" | grep -Fx 'agent-skills-main/run-plan/SKILL.md'
   tar -tzf "$archive" | grep -Fx 'agent-skills-main/MODEL_TIERS.md'

   local_home="$tmp_dir/home-local"
   mkdir -p "$local_home/.agents"
   HOME="$local_home" "$repo_root/install.sh"
   assert_installed_files "$local_home/.agents/skills"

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
   assert_installed_files "$git_home/.agents/skills"

   archive_home="$tmp_dir/home-archive"
   mkdir -p "$archive_home/.agents"
   (
     cd "$tmp_dir"
     HOME="$archive_home" TARBALL_URL="file://$archive" \
       bash < "$repo_root/install.sh"
   )
   assert_installed_files "$archive_home/.agents/skills"
   ```

   Confirm the git installer output contains `Source` and `git repository`. The trap returns to `$repo_root` and removes only `$tmp_dir`.
6. Run `git status --short` and confirm only `MODEL_TIERS.md`, `plan-task/SKILL.md`, `pr-triage/SKILL.md`, `README.md`, `run-plan/SKILL.md`, and the untracked plan set are present. No temporary fixture may remain in the repository.

## Model recommendation

- **Overall tier:** standard — the synchronized edits are mechanical, but execution-preflight compatibility and focused legacy/current scenarios require careful prompt behavior changes.
- **Compatible model range:** Claude Sonnet 5.5; OpenAI GPT-6.1 Terra; Google Gemini 4 Hydrogen; Kimi (Moonshot) Kimi K3.1 Pro with `reasoning_effort: "high"`; Qwen (Alibaba) Qwen3.7 Plus; Grok (xAI) Grok 4.6.
- **Execution compatibility:** Match the provider and suggested model name, accept a verified higher-tier model, and retain legacy exact-ID compatibility. Record the actual provider, suggested model name, runtime ID when available, and tier in the execution log. No model-availability preflight is required.

## How to execute

Run `/run-plan` with the index to execute this part first, or name this part to run it standalone. Part 01 depends on this part and must fork the updated `/plan-task`; part 02 remains separately selectable after part 01.
