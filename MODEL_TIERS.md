# Model tier policy

`MODEL_TIERS.md` is the canonical, hand-edited source for model-tier data in
this repository. Do not edit model IDs, provider coverage, tier definitions,
compatibility rules, or the checked-as-of date in any generated consumer.

## Updating this policy

1. Edit this file and verify provider information against its authoritative
   source.
2. Run `scripts/sync-model-tiers.sh`.
3. Run `scripts/sync-model-tiers.sh --check`.
4. Review `run-plan/SKILL.md` whenever the tier meanings, compatible-model
   range format, or provider-switch policy changes.

The synchronizer manages these consumers:

- `plan-task/SKILL.md`
- `pr-triage/SKILL.md`
- `README.md`

The marker-delimited block below is copied byte-for-byte into each consumer.
It is the only model-tier matrix or model-ID recency statement that may be
edited by hand.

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

## December 2026 research basis

This refresh uses Artificial Analysis Intelligence Index v5.0.2 and Coding Agent
Index, with Terminal-Bench 4.1 results as a second coding benchmark. Scores
from different index versions are not directly comparable. Prices below are
first-party standard API rates per 1M input/output tokens unless noted.

- **Kimi:** K3.1 Pro remains the current flagship and covers every tier through
  low, high, and max reasoning effort. K2 models are closed to new users and are
  planned for retirement by the end of December 2026.
- **OpenAI:** Terra remains the standard-tier default at $1/$5. GPT-6.2 Sol
  improves on 6.1 Sol at the same $2/$10 rate, making it the large-tier choice.
  GPT-6.3 Astra is the new frontier default at $8/$40; it scores 64 on
  Artificial Analysis v5.0.2 and leads the compared models on Terminal-Bench
  4.1 at 67.3%.
- **Google:** Hydrogen replaces 3.8 Flash at standard, with a $1.50/$7.50 rate
  and a Terminal-Bench 4.1 score of 57% versus 18.2%. Neon is the large-tier
  choice at $3/$15 and leads the Artificial Analysis Coding Agent Index at
  58.6. Carbon is now available to all paying developers and takes the frontier
  slot for the hardest long-horizon work; its introductory pricing ended on
  November 30.
- **Anthropic:** Fable 5.2 is generally available as `claude-fable-5-2` at
  $8/$40. It leads Artificial Analysis v5.0.2 at 65 and improves on Opus 5.5
  across demanding coding and reasoning evaluations, so it now occupies the
  frontier tier. Opus 5.5 remains the $4/$20 large-tier daily driver.
- **Qwen:** Qwen4-Max became generally available on November 16. At $1.50/$4.50
  it is cheaper than Qwen3.8-Max's $2/$6 while targeting more complex reasoning,
  coding, and agent tasks, so it now covers large and frontier. Flash and Plus
  remain the small and standard choices.
- **Grok:** Grok 4.7 remains xAI's current flagship at $2/$6, with no higher
  general-purpose production API model. The existing small and standard
  mappings remain current.

Sources: [Artificial Analysis Intelligence Index v5.0.2](https://artificialanalysis.ai/evaluations/artificial-analysis-intelligence-index),
[Kimi model availability](https://platform.moonshot.ai/docs/models),
[Kimi K3.1 Pro API guide](https://platform.moonshot.ai/docs/guide/kimi-k3-1-pro-quickstart),
[OpenAI GPT-6.2 Astra and Sol launch and pricing](https://openai.com/index/introducing-gpt-6-2-astra-sol/),
[OpenAI GPT-6.3 Astra launch, benchmarks, and pricing](https://openai.com/index/introducing-gpt-6-3-astra/),
[Google Gemini 4 Hydrogen launch and pricing](https://blog.google/innovation-and-ai/models-and-research/gemini-models/introducing-gemini-4-hydrogen/),
[Google Gemini 4 Neon launch, benchmarks, and pricing](https://blog.google/innovation-and-ai/models-and-research/gemini-models/introducing-gemini-4-neon/),
[Google Gemini 4 Carbon availability](https://blog.google/innovation-and-ai/models-and-research/gemini-models/gemini-4-carbon-now-available/),
[Anthropic Fable 5.2 launch, benchmarks, and pricing](https://www.anthropic.com/claude-fable-and-mythos-5-2),
[Qwen4-Max availability](https://qwenlm.github.io/qwen-code-docs/en/blog/updates/weekly-update-2026-11-19/),
[Alibaba Cloud model pricing](https://www.alibabacloud.com/help/en/model-studio/model-pricing),
and [xAI model availability](https://docs.x.ai/docs/models).
