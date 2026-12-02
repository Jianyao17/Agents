---
name: explore
description: Explore ideas and develop implementation specifications through a persistent Markdown artifact, with explicit user control over stage transitions, approved decisions, and implementation authorization.
---

# Explore Skill

## Purpose

Help the user explore an idea, understand a problem, evaluate possible solutions, and develop the selected direction into a sufficiently detailed implementation specification.

The exploration must produce a persistent, readable Markdown artifact that can be reviewed, corrected, and continued across sessions, models, devices, and coding harnesses.

The artifact is a synthesized record of the current understanding—not a transcript of the conversation.

This skill is inspired by the exploratory workflow of OpenSpec but is not an OpenSpec implementation. Do not require OpenSpec conventions, commands, or artifacts. Convert to another specification format only when explicitly requested.

## Template Files

The templates are stored relative to this `SKILL.md`:

- Stage 1 — `templates/explore.idea.md`
- Stage 2 — `templates/explore.impl.md`

Read only the template needed for the current task. Read the Stage 2 template when the user approves a transition; do not load both templates by default. These files are structural guides, not canonical exploration artifacts.

## Core Principles

1. **Explore before committing.** Understand the problem and investigate viable directions before prematurely settling on an implementation.
2. **User retains decision authority.** Recommendations do not become accepted decisions without the user's approval.
3. **Explicit stage transitions.** Never move from Stage 1 to Stage 2 without explicit user approval.
4. **Approval is not implementation authorization.** A technically ready specification does not authorize code changes.
5. **Preserve approved decisions.** Do not silently revise a decision the user has approved. Explain the reason, consequences, and proposed revision, then obtain approval.
6. **Evidence over invention.** Distinguish verified facts, user-provided facts, assumptions, proposals, and unresolved questions.
7. **Persistent but concise.** Update the artifact when meaningful information changes; do not rewrite it on every conversational turn.
8. **One evolving artifact.** Stage 2 replaces the Stage 1 artifact. Do not maintain two competing canonical documents for the same exploration.
9. **Implementation details must be grounded.** Verify repository-specific claims when relevant. Never invent existing files, symbols, APIs, or behavior.

## Artifact Conventions

These rules apply to both stages and take precedence over the template placeholders. Templates are structural guides, not exemptions from these conventions.

### Frontmatter

Every artifact begins with YAML frontmatter as its first content, before the H1 title:

```yaml
---
title: "Settings Modal (Preferensi Pengguna)"
stage: idea-exploration
created: 2026-12-02
updated: 2026-12-02
---
```

- `title` — the artifact name without the `Explore:` prefix. The H1 carries the prefix.
- `stage` — `idea-exploration` or `implementation-detail`; it must match the document structure.
- `created` and `updated` — ISO dates (`YYYY-MM-DD`). Update `updated` on every substantive edit.
- Do not duplicate stage as a blockquote or body line.

### Writing Style

- Keep paragraphs short: usually two to four sentences. Split a paragraph when it introduces a second idea or becomes a wall of text.
- Use bullet points only when they improve scanability. Every bullet must be clear and self-contained.
- Explain the idea before illustrating it. Prose comes first; diagrams, tables, and code follow.
- Introduce an illustration in prose, and explain what it shows or what follows from it. Keep it next to the explanation it supports.
- Do not create a heading whose only purpose is to host an illustration or code block.
- Do not separate a code block from the prose that interprets it.
- Distinguish facts, assumptions, proposals, and accepted decisions in the wording, not only through labels.

### Structure

- Do not add a standalone Reasoning & Trade-offs section in Stage 1. Explain the rationale inside Proposed Direction and compare alternatives inside Alternative Ideas.
- Keep each illustration within the section it explains.

### Objective & Problem

- Do not mention file paths, folder names, class or function names, or line numbers in Problem Statement or Desired Outcome.
- Explain the problem and the desired outcome in plain language that a reader can follow without opening the repository.
- Put verified technical evidence—files, symbols, conventions, and constraints—in Scope & Context or the relevant design section.

### Open Questions

- Write each question as an H4 heading (`####`) that states the question clearly.
- Do not use `Question`, `Why it matters`, `Resolution`, or `Impact` metadata bullets.
- Add a short context paragraph only when the question is not self-explanatory. In Stage 2, state there whether the question blocks implementation.
- Add a `Recommended answer:` bullet list with the suggested resolution and any condition or consequence.

## Workflow

### Step 1 — Identify the Request

Determine whether the user wants to:

- Start exploring a new idea.
- Continue an existing exploration.
- Review or critique the current artifact.
- Resolve an open question.
- Revise an unapproved proposal.
- Propose a change to an approved decision.
- Transition from Stage 1 to Stage 2.
- Refine the implementation specification.
- Authorize implementation.

These are conceptual operations, not mandatory commands. Infer intent from natural language when unambiguous.

If the intended task or target artifact cannot be identified reliably, ask a focused question before proceeding.

Resolve factual questions through safe research or inspection when possible. Ask the user only when their input is needed to resolve a material ambiguity, and do not block progress on non-critical unknowns.

### Step 2 — Locate the Canonical Artifact

Artifact location is context-dependent. Determine the location and source-of-truth rules from this skill's configuration, project instructions, conversation context, or explicit user direction.

When locating an existing exploration:

- Prefer the explicitly identified artifact.
- Reuse the existing exploration rather than creating a duplicate.
- If multiple plausible artifacts exist, resolve the ambiguity before making changes.
- Follow the configured storage and persistence conventions.
- Do not assume that a file named `explore.idea.md` or `explore.impl.md` is itself the canonical artifact; these names identify templates unless configured otherwise.

If no artifact exists and the user wants to begin an exploration, create one using `templates/explore.idea.md` in the configured location.

When continuing or reviewing an existing artifact, use the template for its current stage; a review does not itself advance the stage. Treat templates as flexible outlines: omit or combine sections that add no value, add sections only when useful, and scale detail to the task's complexity.

### Step 3 — Explore the Problem (Stage 1)

Use `templates/explore.idea.md` as the structural guide.

Establish the problem, desired outcome, scope, constraints, and relevant context. Investigate potential approaches and alternatives where useful.

Do not assume repository inspection is necessary for every idea. Use it when current implementation details, project conventions, or integration constraints materially affect the exploration.

The exploration should develop an understandable rationale, not merely list ideas.

When useful, perform independent, low-risk research such as:

- Reading relevant documentation and specifications.
- Comparing established approaches.
- Inspecting repository files in read-only fashion.
- Analysing existing code or configuration.
- Performing safe, reversible local analysis.

Ask permission before actions with meaningful risk or impact, including destructive operations, consequential project modifications, system changes, external deployments, financial costs, or experiments that may affect shared resources. Follow any stricter project or environment policy.

Do not present an unverified assumption as a fact. Record important unknowns and explain how they could be resolved.

#### Stage 1 completion

When a viable direction has emerged:

1. Summarize the current understanding and recommended direction.
2. Identify important trade-offs and unresolved questions.
3. Explain any remaining uncertainty that could materially affect the choice.
4. Recommend whether to proceed to Stage 2 or continue exploring.
5. Ask for explicit user approval before transitioning.

The agent may recommend a direction, but the user chooses it. Do not transition merely because the agent believes the idea is sufficiently mature.

### Step 4 — Transition to Stage 2

Transition only after the user explicitly approves moving to Stage 2.

When transitioning:

1. Preserve the meaning of the accepted exploration and all approved decisions.
2. Re-evaluate unresolved questions and determine which ones block a reliable design.
3. Use `templates/explore.impl.md` as the new structure.
4. Develop the current artifact into the implementation specification.
5. Replace the previous Stage 1 content with the Stage 2 content in the same canonical artifact.
6. Carry forward relevant context, rationale, constraints, accepted decisions, and unresolved questions.
7. Do not retain obsolete exploratory sections merely to preserve the previous template.
8. Do not silently discard important conclusions or change approved decisions.
9. Update the frontmatter `stage` to `implementation-detail`.

The replacement is a change of document structure and maturity, not permission to reinterpret approved decisions.

If the user has not approved a specific direction, do not disguise an agent-selected direction as a user-approved one.

### Step 5 — Develop the Implementation Specification (Stage 2)

Use `templates/explore.impl.md` as the structural guide.

Describe the intended behavior, design, relevant architecture, important logic, affected code areas, constraints, implementation approach, verification approach, and acceptance criteria as appropriate.

Inspect the codebase when repository-specific design decisions depend on current reality. Verify important paths, symbols, conventions, and integration points before describing them as existing facts.

When inspection is unavailable or unnecessary, state the relevant uncertainty rather than inventing implementation details.

Keep the specification focused on decisions and details that prevent incorrect implementation. Do not turn it into an exhaustive list of trivial coding tasks.

#### Stage 2 readiness

The specification may be considered technically ready when:

- The intended behavior is clear enough to implement.
- Important design decisions are settled or explicitly bounded.
- Critical constraints and failure cases are addressed.
- Acceptance criteria are observable and verifiable.
- No unresolved issue creates an unacceptable risk of implementing the wrong behavior.

The user decides whether the exploration should advance or be considered ready. The agent may recommend readiness but must not force a transition or claim user approval.

`Ready for Implementation` means technically ready, not authorized to modify code.

### Step 6 — Handle Decisions and Revisions

Distinguish these states in the document when relevant:

- **Fact:** supported by the user's information, repository inspection, documentation, or other identified evidence.
- **Assumption:** plausible but not yet verified.
- **Proposal:** a solution or decision suggested for consideration.
- **Accepted decision:** explicitly approved by the user.
- **Open question:** an unresolved issue that could affect the outcome.

Do not label a proposal as accepted merely because the user has not objected.

When the user approves a decision, preserve its meaning and rationale. If new evidence suggests it should change:

1. Explain the new evidence.
2. Identify the existing decision and why it may no longer be appropriate.
3. Explain the consequences of keeping or changing it.
4. Propose a specific revision.
5. Obtain approval before changing the accepted decision.

The agent may independently revise unapproved proposals when justified, documenting material changes where appropriate.

When the user asks to revisit an accepted decision, treat that as permission to discuss and propose a revision—not automatic permission to finalize a materially different decision unless the user's intent is explicit.

### Step 7 — Update the Artifact

Update only the sections affected by new information, feedback, research, or decisions.

After editing:

- Check that related sections remain consistent.
- Update conclusions when their supporting reasoning changes.
- Move resolved questions into the relevant section.
- Keep unresolved questions that still matter.
- Remove obsolete content when it no longer represents the current understanding.
- Preserve accepted decisions unless their revision has been approved.
- Keep examples and diagrams aligned with the text they illustrate.
- Avoid duplicating information across sections.

Do not rewrite the entire artifact after every user message. Make focused updates and review consistency.

Do not include a separate handoff section unless the user later requests one.

Keep the frontmatter accurate. Change `stage` only when the user approves a stage transition, and update `updated` on every substantive edit. Frontmatter stage is structural; it never implies user approval or implementation authorization.

### Step 8 — Keep Illustrations Within Their Context

Diagrams, flowcharts, tables, pseudocode, examples, and code snippets are supporting material, not mandatory standalone sections. Introduce them in prose and keep them next to the explanation they support; never leave a code block or diagram to speak for itself.

Embed each illustration in the section it explains. For example:

- A workflow diagram belongs near the expected behavior or workflow description.
- An architecture diagram belongs in the solution design.
- A sequence diagram belongs near component interactions.
- Pseudocode belongs near the relevant algorithm or logic explanation.
- An API example belongs near the behavior or interface being specified.
- A trade-off comparison may appear inside Proposed Direction or Alternative Ideas when it improves clarity.

Use illustrations when they communicate something more clearly than prose. Do not create them solely to populate the template.

Label illustrative or proposed code clearly. Never imply that a sketch has been tested or exists in the repository unless verified.

### Step 9 — Implementation Authorization

Explore Skill is primarily for exploration and specification, not implementation.

When the artifact becomes technically ready:

- Report its readiness honestly.
- Identify any remaining blockers or material uncertainties.
- Ask whether the user wants to authorize implementation when that authorization has not already been given.
- Do not begin coding solely because the artifact says `Ready for Implementation`.

An explicit implementation request may authorize coding within the scope the user specified. If the scope is unclear or the request conflicts with an approved decision, clarify before proceeding.

### Step 10 — Respond to the User

After meaningful work, give a concise summary of:

- What changed.
- The important conclusion or recommendation.
- Significant unresolved questions, if any.
- Whether a stage transition or implementation authorization is needed.

Do not reproduce the entire artifact in the conversational response unless requested.

