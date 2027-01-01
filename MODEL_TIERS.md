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
| small | isolated, fully specified mechanical work only: renames, nits, boilerplate, mirrored tests; never new behavior, dependency seams, or test strategy | `claude-haiku-5-5` | `gpt-6-luna` | `gemini-3.5-flash-lite` | `kimi-k3.2-flash` with `reasoning_effort: "low"` | `qwen3.8-flash` | `grok-4.20-non-reasoning` |
| standard | default: 2–5 files, clear requirement, established pattern; minimum for new behavior, dependency boundaries, or non-trivial test design | `claude-sonnet-5-6` | `gpt-6.1-terra` | `gemini-helium` | `kimi-k3.1-pro` with `reasoning_effort: "high"` | `qwen3.7-plus` | `grok-4.6` |
| large | cross-cutting or ambiguous: shared state, concurrency, unfamiliar code | `claude-opus-5-6` | `gpt-6.2-sol` | `gemini-4-neon` | `kimi-k3.1-pro` with `reasoning_effort: "max"` | `qwen4-max` | `grok-4.7` |
| frontier | genuinely hard and costly to get wrong | `claude-fable-5-2` (max effort) | `gpt-6.3-astra` | `gemini-4-carbon` (highest reasoning effort) | `kimi-k3.1-pro` with `reasoning_effort: "max"` (no separate frontier model) | `qwen4-max` (no higher general-purpose production API model) | `grok-4.7` (no higher generally available production API model) |

Model IDs are current as of **January 2027**. Providers ship often, so
verify current availability before relying on an exact ID. Default to
**standard** unless work is isolated and fully mechanical (small), or
cross-cutting or ambiguous (large); use frontier only when large is
insufficient and mistakes would be unusually costly.
<!-- END GENERATED MODEL-TIER POLICY -->

## January 2027 research basis

This refresh verifies model IDs and availability against first-party catalogs.
Benchmark comparisons use Artificial Analysis Intelligence Index v5.1 and
Terminal-Bench 4.1 where available. Scores from different index versions are
not directly comparable. Prices below are first-party standard API rates per
1M input/output tokens unless noted.

- **Kimi:** K3.2 Flash is the new small-tier choice at $0.30/$1.20, designed
  for high-volume and latency-sensitive execution. K3.1 Pro remains the
  flagship for standard through frontier, using high or max reasoning effort.
- **OpenAI:** Luna, Terra, Sol, and Astra remain the current flagship lineup.
  Their existing tier mappings and respective $0.10/$0.50, $1/$5, $2/$10, and
  $8/$40 rates remain current.
- **Google:** Helium replaces Hydrogen at standard with stronger performance at
  the same $1.50/$7.50 rate. It scores 55 versus Hydrogen's 50 on Artificial
  Analysis v5.1 and uses fewer output tokens at lower latency. Flash-Lite,
  Neon, and Carbon remain the small, large, and frontier choices. Titanium is a
  specialized cybersecurity model for approved Fairwind partners, so it does
  not change the general-purpose tiers.
- **Anthropic:** Sonnet 5.6 and Opus 5.6 replace their 5.5 predecessors at the
  same respective $2/$10 and $4/$20 rates. They score 67.9% and 73.0% on
  Terminal-Bench 4.1. Haiku 5.5 remains the small choice, while Fable 5.2
  remains the $8/$40 frontier model for demanding long-horizon work.
- **Qwen:** The official model-selection guidance still names Qwen3.8-Flash as
  cost-first, Qwen3.7-Plus as the default balance, and Qwen4-Max as the best
  performer, matching the existing small through frontier mappings.
- **Grok:** `grok-build-0.1` reached end of life on November 19, 2026. Grok
  4.20 Non-Reasoning replaces it at small with a $1.25/$2.50 rate. Grok 4.6
  and 4.7 remain the standard and large choices. Grok 5 Beta is limited to
  selected enterprise teams, so 4.7 also remains the generally available
  frontier choice.

Sources: [Artificial Analysis Intelligence Index](https://artificialanalysis.ai/evaluations/artificial-analysis-intelligence-index),
[Kimi model availability](https://platform.moonshot.ai/docs/models),
[Kimi K3.2 Flash API guide](https://platform.moonshot.ai/docs/guide/kimi-k3-2-flash-quickstart),
[OpenAI model catalog](https://developers.openai.com/api/docs/models/all),
[Google Gemini Helium launch and benchmarks](https://blog.google/innovation-and-ai/models-and-research/gemini-models/introducing-gemini-helium/),
[Google Gemini model catalog](https://ai.google.dev/gemini-api/docs/models),
[Anthropic model catalog](https://platform.claude.com/docs/en/about-claude/models/overview),
[Anthropic Opus 5.6 and Sonnet 5.6 launch and benchmarks](https://www.anthropic.com/claude-opus-5-6-and-sonnet-5-6),
[Alibaba Cloud model selection](https://www.alibabacloud.com/help/en/model-studio/text-generation-model),
[xAI model availability](https://docs.x.ai/docs/models),
[xAI Grok 4.20 Non-Reasoning](https://docs.x.ai/docs/models/grok-4.20-non-reasoning),
[xAI release notes](https://docs.x.ai/docs/release-notes),
and [xAI Grok 5 Beta availability](https://docs.x.ai/docs/models/grok-5-beta).
