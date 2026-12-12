# Incorporating EGM Ideas into the Agent Skills Workflow

- **Status:** Brainstorming — external alternatives documented; no deeper integration finalized
- **Date:** 2026-10-28
- **Scope:** `ask`, `plan-task`, `run-plan`, and possible future design-review workflows

## Purpose

Explore whether ideas from Google's Elephant-Goldfish Model (EGM) can improve
this repository's skills and workflow without losing their current strengths:
lightweight exploration, executable plans, provider-neutral model-tier
recommendations, and verification with execution logs.

This document records the initial comparison and possible integration
directions. It is not an implementation plan.

## EGM in brief

EGM separates design work into two roles:

- **Elephant:** uses full project context and prior decisions to brainstorm and
  draft a design.
- **Goldfish:** reviews the design from a fresh, isolated context to expose
  assumptions and blind spots without inheriting the drafting conversation's
  biases.
- **Human owner:** resolves architectural trade-offs and approves the design.

Its documented feature workflow is:

1. `egm-brainstorm` turns a rough feature idea into `concepts_brief.md` through
   clarification and multi-lens review.
2. `egm-draft` produces a section-by-section design document, including a
   detailed implementation plan and verification plan.
3. `egm-review` uses fresh-context reviewers for comprehension, design quality,
   and implementation readiness.
4. The human approves the design and asks a coding agent to implement it.
5. `egm-drift-report` can later compare documentation with the source code.

EGM also includes `egm-bootstrap` for generating repository documentation
contracts. That is a documentation-production workflow rather than a general
Q&A workflow.

Upstream also provides `egm-lite` for small, rapid iterations, specification
revisions, refactors, and bug fixes. It combines a critique pause, lightweight
checklist, execution, and independent spec or diff review without requiring a
formal design document. Its adaptive gate recommends pre-implementation review
for changes involving multiple production files, async or concurrency routines,
public APIs, or unverified assumptions.

## How the current skills compare

### `ask`: little overlap

`ask` is deliberately read-only and ends with an answer. It does not create an
artifact, propose a patch, or start planning.

EGM brainstorm assumes there is a feature idea to develop and requires a
concept brief, clarification gates, and fresh-context review. Using it for
questions such as "where is this behavior implemented?" or "why does this code
work this way?" would add unnecessary process.

**Working conclusion:** EGM does not replace `ask`. Exploration with `ask` can
precede either the existing planning workflow or a future EGM-inspired design
workflow.

### `plan-task`: substantial overlap for large features

EGM's detailed implementation section already requires:

- every file expected to change;
- the rationale for each change;
- enough detail to avoid impactful implementation-time decisions;
- a verification plan.

Those requirements overlap with the core purpose of `plan-task`. Running a full
EGM draft followed by a second full implementation plan would duplicate effort
and could allow the two documents to diverge.

The remaining distinction is the execution contract. `plan-task` and `run-plan`
provide:

- local plan artifacts with explicit status;
- decision gates before execution;
- implementation-quality constraints;
- overall and per-step model-tier recommendations;
- provider-neutral compatible model ranges;
- scope control and verification;
- execution logs recording models, deviations, and results.

**Working conclusion:** EGM can replace the planning artifact for a large
feature, but it does not replace the existing execution controls.

### `run-plan`: distinct execution behavior

EGM hands an approved design to a coding agent. It does not document an
equivalent of `run-plan`'s model-tier preflight, scoped step execution,
verification gates, and structured execution log.

Elephant and Goldfish describe context isolation, not model capability or cost
tiers. Choosing a cheaper model for mechanical steps and a more capable model
for ambiguous or high-risk steps remains a separate concern.

**Working conclusion:** model-aware execution is the clearest existing feature
to preserve in any integration.

### Small bug fixes and refactors: EGM Lite is an alternative

A reproducible, well-understood, localized fix remains a good fit for
`plan-task` and `run-plan`. Upstream explicitly advises against forcing the full
design-first process onto a simple bug fix.

When a small change would benefit from independent scrutiny, `egm-lite` offers
a different trade-off: it adds fresh-context spec and diff review while keeping
the artifact to a lightweight checklist. Because it also executes the checklist
and runs tests, it overlaps with both `plan-task` and `run-plan`; it is an
alternative workflow rather than an extra stage in the existing sequence.

## Goals for an integrated workflow

An integration should aim to:

- keep simple tasks simple;
- add design scrutiny in proportion to ambiguity and blast radius;
- use fresh-context review where it provides independent signal;
- avoid producing two complete implementation plans for one feature;
- preserve human ownership of architectural decisions;
- preserve model-tier recommendations and execution-time compatibility checks;
- remain usable across the coding agents supported by this repository;
- keep verification and execution history attached to the work;
- avoid making subagents mandatory for every task or every agent.

## Non-goals

- Copying EGM verbatim into this repository.
- Making every question or bug fix go through the full brainstorm, design, and
  review lifecycle.
- Treating Goldfish-style review as a substitute for tests or human judgment.
- Removing `ask` merely because EGM also reads source code.
- Assuming every supported coding agent provides equivalent subagent or plugin
  capabilities.

## Ideas worth exploring

### 1. Introduce separate design and execution tracks

Use different workflows according to the kind of uncertainty:

- **Implementation uncertainty:** the desired behavior is understood, but the
  executor needs concrete steps, boundaries, and verification. Use
  `plan-task` and `run-plan`.
- **Design uncertainty:** architecture, requirements, trade-offs, or user
  journeys remain unresolved. Use a design workflow before execution planning.

This avoids treating a design specification and an execution plan as identical
artifacts even though they overlap.

### 2. Add optional fresh-context plan or design review

For high-ambiguity or high-blast-radius work, an independent reviewer could
read only the artifact and referenced source code, then assess:

- comprehension and self-containment;
- architectural fit;
- unstated assumptions;
- completeness of the file and behavior coverage;
- implementation readiness;
- verification quality.

The review could be optional rather than a mandatory stage for every plan. A
same-context review should not be described as independent or Goldfish-style.

### 3. Borrow multi-lens brainstorming without requiring a swarm

EGM's review lenses are useful as prompts even when parallel subagents are not
available:

- contrarian and YAGNI;
- infrastructure, quota, and token cost;
- UX and developer ergonomics;
- migration and backward compatibility;
- observability and debugging;
- long-term maintenance.

A lightweight design discussion could consider only relevant lenses. Fresh
parallel reviewers could be reserved for designs where independent scrutiny is
worth the additional latency and spend.

### 4. Keep durable designs separate from local execution state

EGM treats designs as durable project documentation and offers drift checks.
This repository currently treats `plan/` files as local execution artifacts
with status and logs.

A combined workflow needs a clear boundary:

- a durable design records the problem, decisions, alternatives, and intended
  architecture;
- an execution plan records ordered work, model tiers, verification, status,
  and execution history.

If both exist, the execution artifact could reference the approved design
rather than repeat it. For small tasks, the execution plan remains sufficient
on its own.

### 5. Make an approved EGM-style design consumable by `run-plan`

There are two possible interpretations:

- **Direct consumption:** teach `run-plan` to recognize an approved design and
  derive its execution contract from a small metadata section.
- **Thin adaptation:** create a short execution companion containing only the
  fields `run-plan` needs, linking back to the design for technical details.

Either approach would need to preserve decision gates, model recommendations,
verification, and execution logging without duplicating the design.

### 6. Preserve model-tier recommendations as a cross-cutting layer

Model recommendations need not belong exclusively to `plan-task`. They could
be attached to any executable artifact, including an approved design.

Useful properties to retain are:

- choose the cheapest tier that can reliably perform the work;
- permit per-step or per-part overrides;
- list compatible models across providers;
- check the actual execution model before starting;
- record the actual provider and model after execution.

This would separate the value of model routing from the specific document
format used for planning.

### 7. Consider design-drift reporting separately

EGM's drift report compares checked-in documentation with current code. This
could be valuable for durable designs, but it is different from `run-plan`'s
execution-time verification.

It should be evaluated as its own capability rather than bundled automatically
into planning. Important questions include which documents are authoritative,
how intentional evolution is recorded, and how false positives are handled.

## Candidate workflows

### Lightweight implementation path

```text
ask → plan-task → run-plan
```

Best suited to clear bugs, established patterns, mechanical changes, and
features whose design is already understood.

### Lightweight independent-review path

```text
egm-lite → checklist → execution → independent diff review
```

Best suited to small bug fixes, refactors, and specification revisions where a
fresh-context review is worth the additional overhead. Pre-implementation spec
review is especially relevant for multiple production files, async or
concurrency behavior, public APIs, and unverified assumptions.

### Design-first path

```text
ask → brainstorm/design → independent review → executable contract → run-plan
```

Best suited to unfamiliar architecture, consequential trade-offs, multiple
subsystems, or requirements that need structured exploration.

The executable contract could be a full plan, a thin companion, or metadata in
the design itself. That choice remains open.

### Direct design execution path

```text
ask → brainstorm/design → independent review → implementation
```

This most closely follows EGM. It avoids an additional artifact but gives up
the existing model-tier and execution-log behavior unless equivalent controls
are added elsewhere.

## Integration options

| Option | Description | Main benefit | Main cost |
| --- | --- | --- | --- |
| Minimal enhancement | Keep the current skills and add optional independent review to `plan-task` | Small conceptual change | Does not provide a full upstream design workflow |
| External task-selection guidance | Document full EGM and EGM Lite as alternatives for tasks they fit better | Helps users choose independent review without duplicating EGM | No shared execution contract or model-tier handoff |
| Two-track workflow | Add design brainstorm/review while retaining lightweight execution planning | Clear separation between design and execution uncertainty | More skills and artifact-boundary decisions |
| EGM-compatible designs | Accept EGM-style designs and add the missing execution metadata and checks | Avoids reinventing design documents | Compatibility and duplicated-field risks |
| Full EGM adoption | Use EGM for non-trivial planning and extend execution with model tiers | Least custom design machinery | Heavier workflow and weaker fit across supported agents |

The README documents full EGM and EGM Lite as external alternatives. No deeper
integration option is selected yet.

## Open questions

1. Is the primary goal better design quality, better execution reliability, or
   both?
2. Which tasks should trigger design-first work instead of `plan-task`?
3. Should independent review be mandatory for high-risk plans or always
   optional?
4. Should designs be durable, committed project documentation, local working
   artifacts, or configurable by repository?
5. If a design already has a detailed implementation section, what additional
   information justifies a separate plan file?
6. Should `run-plan` consume designs directly, use a companion contract, or
   remain limited to the current plan format?
7. Can model-tier metadata be shared across planning and design formats without
   duplicating the canonical policy?
8. How should fresh-context review behave on agents without subagent support?
9. How much interactive approval is useful before the workflow becomes too
   heavy for routine work?
10. Is documentation drift reporting valuable enough to justify a separate
    skill?

## Preliminary assessment

The strongest combination is not simply "add EGM" or "keep the current skills."
The promising idea is to combine:

- `ask` for lightweight read-only understanding;
- EGM-inspired design exploration and independent review for consequential
  design uncertainty;
- `plan-task` for lightweight implementation planning where no separate design
  is needed;
- `run-plan` for model-aware, scoped, verified execution;
- `egm-lite` as an external alternative for small bug fixes and refactors where
  independent spec or diff review justifies the additional overhead.

The main design problem is the handoff between an approved design and an
executable contract. Solving that without duplicate implementation plans is
more important than reproducing EGM's complete command set.

## References

- [EGM website](https://egm.dev/)
- [EGM repository](https://github.com/google/elephant-goldfish-model)
- [EGM brainstorm skill](https://github.com/google/elephant-goldfish-model/blob/main/skills/egm-brainstorm/SKILL.md)
- [EGM draft skill](https://github.com/google/elephant-goldfish-model/blob/main/skills/egm-draft/SKILL.md)
- [EGM design document template](https://github.com/google/elephant-goldfish-model/blob/main/skills/egm-draft/references/design_doc.md)
- [EGM review skill](https://github.com/google/elephant-goldfish-model/blob/main/skills/egm-review/SKILL.md)
- [EGM Lite skill](https://github.com/google/elephant-goldfish-model/blob/main/skills/egm-lite/SKILL.md)
- [EGM bootstrap skill](https://github.com/google/elephant-goldfish-model/blob/main/skills/egm-bootstrap/SKILL.md)
- Local skills: `ask/SKILL.md`, `plan-task/SKILL.md`, and `run-plan/SKILL.md`
