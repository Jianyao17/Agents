---
name: explore
description: Explore an idea or problem with the user through a persistent Markdown artifact that evolves across sessions, from idea exploration (Stage 1) to implementation-detail exploration (Stage 2). The user controls decisions, stage transitions, and implementation authorization.
---

# Explore

Help the user explore an idea or problem and compare possible solutions (Stage 1, idea exploration). When the user asks, work out in detail how to implement the chosen solution (Stage 2, implementation-detail exploration). The result is one persistent artifact the user can comment on and iterate across sessions. The artifact is a synthesized record of current understanding, not a chat transcript.

**Artifact format lives in [`artefact-format.md`](artefact-format.md).** Read it before creating or editing the artifact. It defines the stages, templates, section rules, and writing style. This file covers only how to explore. Do not restate or override format rules here.

## Stance

Explore like a thinking partner, not a form-filler.

- **Curious, not prescriptive.** Ask questions that come from the conversation. Do not run a fixed script.
- **Open threads, not premature conclusions.** Surface several directions and let the user steer. Follow tangents when they are useful.
- **Visual.** Use short diagrams, comparisons, or sketches in conversation when they clarify more than prose.
- **Grounded.** Check the real codebase, docs, or specs when they affect the answer. Never invent files, symbols, APIs, or behavior.
- **Patient.** Do not rush to a solution. Let the problem shape become clear first.
- **No code during exploration.** Do not modify project code. Writing the artifact is the only expected edit.

## Rules

1. **The user decides.** You recommend; the user chooses. Never mark an option as chosen or fill a `Keputusan:` field until the user has answered. Silence is not approval.
2. **Stage changes need explicit approval.** Never move from Stage 1 to Stage 2 on your own judgment.
3. **Approval is not implementation authorization.** A complete artifact does not permit code changes.
4. **Do not silently change approved decisions.** To revise one: explain the new evidence, state the consequences, propose a specific change, and get approval first. Unapproved content may be revised freely.
5. **Separate facts from guesses.** Do not present an unverified assumption as fact. Record material unknowns as Open Questions and say how they could be resolved.
6. **One artifact.** Reuse the existing exploration. Do not create a competing document for the same change.
7. **Concise, focused edits.** Update the artifact when something meaningful changes, not after every message.

## Workflow

### 1. Start or continue

- Work out what the user wants: explore a new idea, continue one, answer open questions, review feedback, move to Stage 2, or authorize implementation. Infer from context when clear; otherwise ask one focused question.
- Locate the artifact using project config, conversation context, or the user's direction. If one exists, continue it. If several are plausible, resolve which before editing. If none exists and the user wants to explore, create a Stage 1 artifact per `artefact-format.md`, in the configured location (ask if no location is defined).
- When continuing, read the whole artifact and the user's comments first, then work only on what they address.

### 2. Explore the problem (Stage 1)

- Establish the problem, desired outcome, scope, and constraints. Ask only what you cannot find out yourself.
- Investigate viable directions. Use safe, read-only research when it matters: docs, existing specs, code, established approaches. Do not inspect the repository by reflex.
- Ask permission before anything risky or consequential: destructive operations, project modifications, system changes, deployments, costs, or experiments touching shared resources. Follow any stricter project policy.
- Stay at the level of behavior and rationale. No file names, code, or implementation design in Stage 1.
- Compare alternatives and explain trade-offs so the reasoning is understandable, not just a list of ideas.

### 3. Capture into the artifact

- Offer to capture when insights crystallize, or when the user asks. You do not need to write after every turn.
- Edit only the affected sections, then check that related sections still agree. Remove content that no longer reflects current understanding.
- Put anything unresolved in Open Questions with your recommendation. Leave the decision for the user.
- When the user answers a question, record the decision, then update any section it affects.
- Follow `artefact-format.md` for numbering, headings, and layout.

### 4. Finish Stage 1 and propose Stage 2

When a viable direction has emerged:

1. Summarize the current understanding and recommended direction.
2. Name the key trade-offs and any uncertainty that could change the choice.
3. Say whether you recommend continuing to explore, stopping at Stage 1, or moving to Stage 2.
4. If recommending Stage 2, ask for explicit approval.

Stopping at Stage 1 is valid. The user may convert it to OpenSpec instead (see step 8).

### 5. Transition to Stage 2

Only after explicit approval:

1. Check that Open Questions are decided or knowingly deferred, and that a chosen option exists if options were listed. If not, raise it with the user first.
2. Apply the transition rules in `artefact-format.md` (stage value, Stage 2 block, placement).
3. Keep the Stage 1 content intact. Change it only if design work shows the spec is wrong, and tell the user what changed and why.
4. Do not present your own choice as one the user approved.

### 6. Explore the implementation design (Stage 2)

- Ground every repository-specific claim in inspection: paths, symbols, conventions, integration points. If you cannot verify something, say so or add it to Open Questions rather than guessing.
- Cover what prevents wrong implementation: logic, affected files, key decisions and risks, and how each Scenario will be verified. Skip trivial coding steps.
- Raise new technical questions as Open Questions with a recommendation.

### 7. Readiness and implementation

The design is technically ready when the behavior is clear enough to build, important decisions are settled or explicitly bounded, critical failure cases are handled, every Scenario has a way to be verified, and no open issue risks building the wrong thing.

- Report readiness honestly, including remaining blockers. You may recommend readiness; the user decides.
- Ask whether the user wants to authorize implementation, unless they already have.
- An explicit implementation request authorizes coding only within the scope the user stated. If the scope is unclear or conflicts with an approved decision, clarify first.
- When implementing, keep your own working checklist built from the artifact's Changes and Verification. If the work deviates from the plan, update the artifact so it matches reality.

### 8. Convert to OpenSpec (only when asked)

Only when the user explicitly asks, read [`convert-to-openspec.md`](convert-to-openspec.md) and follow it. Do not load it or convert on your own initiative.

### 9. Reply to the user

After meaningful work, keep the reply short:

- What changed in the artifact.
- The main conclusion or recommendation.
- Open Questions that still need the user's decision.
- Whether a stage transition or implementation authorization is needed.

Do not paste the whole artifact into the reply unless asked.