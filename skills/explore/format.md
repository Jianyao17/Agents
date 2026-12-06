# Explore Artifact Format

This file defines how Explore artifacts look. It does not define how to explore; that lives in `SKILL.md`. To change the artifact format, edit this file and the templates, and leave the exploration workflow unchanged.

## Artifact contract

- Keep one canonical Markdown artifact per exploration.
- Treat the artifact as a synthesized record of current understanding, not a transcript of the conversation.
- Make it readable and reviewable across sessions, models, devices, and coding harnesses.
- Stage 2 replaces the Stage 1 content in the same artifact; do not keep two competing canonical documents.

## Stage metadata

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
- Do not add a `status` field.
- Do not duplicate stage as a blockquote or body line.
- After the H1, add a one-sentence `**Goal:**` summary. It orients the reader without replacing Problem Statement or Desired Outcome.

## Templates

- Stage 1 — `templates/explore.idea.md`.
- Stage 2 — `templates/explore.impl.md`.
- Read only the template needed for the current task. Read the Stage 2 template when the user approves a transition; do not load both templates by default.
- Treat templates as structural guides, not canonical artifacts. Omit or combine sections that add no value, add sections only when useful, and scale detail to the task's complexity.
- Do not assume that a project file named `explore.idea.md` or `explore.impl.md` is the canonical artifact.

## Writing Style

- Keep paragraphs short: usually two to four sentences. Split a paragraph when it introduces a second idea or becomes a wall of text.
- Keep each bullet to one idea and roughly one or two lines where possible.
- Use bullet points only when they improve scanability. Every bullet must be clear and self-contained.
- Explain the idea before illustrating it. Prose comes first; diagrams, tables, and code follow.
- Introduce an illustration in prose, and explain what it shows or what follows from it. Keep it next to the explanation it supports.
- Do not create a heading whose only purpose is to host an illustration or code block.
- Do not separate a code block from the prose that interprets it.
- Distinguish facts, assumptions, proposals, and accepted decisions in the wording, not only through labels.

## Formatting

- Use GitHub alerts sparingly: `[!IMPORTANT]` for blocking decisions, `[!WARNING]` for risks or breaking changes, `[!CAUTION]` for destructive or security-sensitive actions, and `[!NOTE]` for useful context. Do not nest alerts or place them consecutively.
- Use tables for comparisons, mappings, and multi-dimensional information.
- Use a Mermaid diagram when the renderer supports it; otherwise use a fenced text diagram.
- Use a diff block for a small change to existing code and a full code block for new code. Label sketches as proposed.
- When the renderer supports file links, use the basename as link text with an optional line range. Otherwise use an inline path. Never put file links in Problem Statement or Desired Outcome.

## Structure

- Keep the template's numbered top-level sections when they help navigation. If a section is removed, renumber the remaining sections.
- Do not add a standalone Reasoning & Trade-offs section in Stage 1. Explain the rationale inside Proposed Direction and compare alternatives inside Alternative Ideas.
- Keep each illustration within the section it explains.
- Place `User Review Required` after Objective and `Change Map` after Solution Design.
- Omit sections that add no value rather than filling every placeholder.
- Do not add a separate handoff section unless the user asks for one.

## Objective & Problem

- Do not mention file paths, folder names, class or function names, or line numbers in Problem Statement or Desired Outcome.
- Explain the problem and the desired outcome in plain language that a reader can follow without opening the repository.
- Put verified technical evidence—files, symbols, conventions, and constraints—in Scope & Context or the relevant design section.

## User Review Required

- Add this section after Objective when a decision, risk, or breaking change needs the user's attention before work continues.
- Keep it to one to three items. This is a review gate, not a second Open Questions section.
- Use GitHub alerts for importance and point to the relevant section for detail.
- Omit the section when nothing blocks progress.

## Change Map

- Use this in Stage 2 only, after the solution design.
- Group changes by component and order components by dependency.
- Use one line per file with `[NEW]`, `[MODIFY]`, or `[DELETE]`, followed by the change and its purpose.
- Put detailed reasoning in the design sections. Do not turn the map into a task list.
- Use horizontal rules between components when it improves scanability.

## Verification Plan

- Separate automated and manual verification.
- Include exact commands when they are known, and label them as proposed until executed.
- Describe the expected result of each check.
- Never claim a test passed unless it was actually run.

## Open Questions

- Write each question as an H4 heading (`####`) that states the question clearly.
- Do not use `Question`, `Why it matters`, `Resolution`, or `Impact` metadata bullets.
- Add a short context paragraph only when the question is not self-explanatory. In Stage 2, state there whether the question blocks implementation.
- Add a `Recommended answer:` bullet list with the suggested resolution and any condition or consequence.

## Changing the format

- Replace the rules in this file and the two templates to adopt a different artifact format.
- Keep the exploration workflow in `SKILL.md` format-agnostic: no step there should require a specific section name, heading, or metadata field.
- If a new format needs different stage semantics, change the workflow deliberately rather than hiding the change in formatting rules.
