# Explore Artifact Format

This file defines how an Explore artifact looks. It does not define how to explore; that lives in `SKILL.md`. To change the artifact format, edit this file and the templates, and leave the exploration workflow unchanged.

## Artifact contract

- Keep one canonical Markdown artifact per exploration, as a single file.
- Treat the artifact as a synthesized record of the current understanding, not a transcript of the conversation.
- Make it readable and reviewable across sessions, models, devices, and coding harnesses.
- Stage 2 uses the same file: it adds a block to the Stage 1 document and never creates a second canonical file.

## Location and naming

Default path:

```text
~/.artefact/<project-name>/<artifact-name>.explore.md
```

- `<project-name>` — kebab-case name of the project folder. Inside a Git repository, use the name of the repository root folder.
- `<artifact-name>` — kebab-case and identical to the `change-id`.
- Use this default unless the user or project instructions name another path.
- When continuing an exploration, reuse the existing artifact. If several plausible artifacts exist, resolve the ambiguity before editing.

## Stages

The stage lives in frontmatter (`stage:`) and decides what may appear in the body.

| `stage` | Focus | Must not contain |
| --- | --- | --- |
| `idea-exploration` | Solution idea and behavior spec | File names, code, algorithms, implementation design |
| `impl-detail-exploration` | Everything in Stage 1 plus implementation design | No restriction |

## Frontmatter

Every artifact starts with YAML frontmatter before the H1 title:

```yaml
---
change-id: add-xxx
stage: idea-exploration
updated: YYYY-MM-DD
---
```

- Exactly three fields: `change-id`, `stage`, and `updated`. Do not add `status` or any other field.
- `change-id` is kebab-case and starts with a verb: `add-`, `update-`, `remove-`, `refactor-`.
- `updated` is the last edit date in ISO format (`YYYY-MM-DD`); set it on every substantive edit.
- The H1 is a short title without an `Explore:` prefix.

## Writing rules (both stages)

1. **Language.** Write the body in simple Indonesian. Keep section headings and OpenSpec keywords (`Why`, `ADDED Requirements`, `Requirement`, `Scenario`, `WHEN`, `THEN`, `SHALL`) in English. Write code, file, and command names as-is.
2. **Short paragraphs.** At most 3 sentences per paragraph, and one topic per paragraph.
3. **Fixed outline.** Follow the section order in this file. Do not add, reorder, or rename sections.
4. **No filler.** Omit sections that do not apply. Never keep an empty section or fill one with "N/A".
5. **Length caps.** What Changes ≤ 6 bullets · Solution Options ≤ 3 options · unresolved Open Questions ≤ 5 at a time · Decisions & Risks ≤ 4 items · code snippet ≈ 15 lines · diagram ≈ 10 nodes.
6. **No repetition.** State each fact once, in one place.
7. **Single source of truth.** The body explains only the chosen option. Alternatives appear only in Solution Options.
8. **No invention.** Unresolved items go to Open Questions, not into the body as guessed facts.

## Templates

- Stage 1 — [`templates/explore.idea.md`](templates/explore.idea.md).
- Stage 2 — [`templates/explore.impl.md`](templates/explore.impl.md).
- Read only the template needed for the current stage; do not load both by default.
- The templates are the canonical skeletons for section order and labels. Treat them as structural guides, not canonical artifacts. Do not assume a project file named `explore.idea.md` or `explore.impl.md` is the artifact.
- Templates use English placeholder hints. Replace them with artifact content in Indonesian, as defined in Writing rules.

## Stage 1 — `idea-exploration`

Use the Stage 1 template: [`templates/explore.idea.md`](templates/explore.idea.md). It fixes the section order and the exact labels; the rules below define what each section must contain.

Section order: Why → What Changes → Non-Goals → Solution Options (optional) → spec block → Open Questions (always last).

### Stage 1 section rules

**Why** — Exactly 3 to 4 sentences in this order: current condition, the problem it causes, the desired result. No TL;DR or separate Goals section; the last sentence covers them.

**What Changes** — Bullets describe the chosen solution in terms of behavior and the user. No file names, code, or implementation terms. Mark an item `**BREAKING**` only when it truly breaks existing behavior.

**Non-Goals** — Always directly below What Changes, even with a single bullet. List what is deliberately out of scope.

**Solution Options** — Include only when there are at least two real alternatives; otherwise omit the whole section.
- Numbered list. Bold option name ending in `<br/>`, explanation on the next line indented 3 spaces, without a `-` marker.
- Exactly one option is marked `(dipilih)`; rejected options keep a one-sentence reason.
- An alternative that changes the spec (different Requirements and Scenarios, not just the approach) needs its own artifact with its own `change-id`. Add only a one-line reference here.

**Spec block (Requirements)**
- Begin with `<!-- spec: capability=nama-capability -->`, one comment per capability. Capability names are kebab-case, verb-noun or noun (`user-auth`, `language-detection`), and cover one purpose each; split a capability whose description needs "dan".
- Use the exact heading levels: `## ADDED Requirements`, `### Requirement:`, `#### Scenario:`. Never add or drop a `#`; a wrong level makes OpenSpec parsing fail silently.
- Allowed operations: `## ADDED Requirements`, `## MODIFIED Requirements`, `## REMOVED Requirements`, `## RENAMED Requirements`.
- **Numbering.** The number comes after the word, never before: `### Requirement: 1. ...`, `#### Scenario: 1a. ...` (requirement number + letter: 1a, 1b, 2a). Numbers are never reused or shifted. Deleting a requirement leaves a gap, which is fine; a new requirement takes the next number. User comments and Verification refer to these numbers.
- The requirement body uses `SHALL` or `MUST` in capitals; the rest of the sentence is Indonesian.
- Every requirement has at least one Scenario written as `**WHEN**` and `**THEN**` bullets. A Scenario must be testable, because it becomes a candidate test.
- Requirements describe observable behavior, not internal mechanics.
- **MODIFIED:** open the existing spec at `openspec/specs/<capability>/spec.md`, copy the entire old requirement block (header through all scenarios), then edit it. Never write a partial block. If the requirement is not truly changing, use ADDED instead.
- **REMOVED:** must include `**Reason**:` and `**Migration**:`.
- **RENAMED:** use a `FROM:` and `TO:` list.

**Open Questions** — Always the last section.
- One bullet per question with a stable ID (`Q1`, `Q2`, ...) that is never reused or shifted.
- Three symmetric lines: the question, `Rekomendasi:`, and `Keputusan:`. The last two start on new lines, indented 2 spaces, joined with `<br/>`, without a `-` marker.
- `Rekomendasi:` is always filled by the agent: the suggested answer plus a one-sentence reason.
- `Keputusan:` stays `belum diputuskan` until the user answers; once answered, it holds the decision.
- Keep answered questions as a decision record; do not delete them.

## Stage 2 — `impl-detail-exploration`

Use the Stage 2 template: [`templates/explore.impl.md`](templates/explore.impl.md). It fixes the section order and the exact labels; the rules below define what each section must contain.

Stage 2 is the whole Stage 1 document, unchanged, plus a block inserted between the spec block and Open Questions. Open Questions always stay last.

### Stage 2 section rules

**Approach** — One or two short paragraphs describing the logic of the approach, then at least one diagram. Pick the diagram type by content: `flowchart` (algorithms, decisions), `sequenceDiagram` (component or service interaction), `stateDiagram-v2` (state changes), `erDiagram` (data structures). One diagram per concept; skip the diagram when the flow is trivial.

**Changes** — Group by component (`###`) and order components by dependency, dependencies first.
- Each file gets a `####` heading with `[NEW]`, `[MODIFY]`, or `[DELETE]` and a link. Link text is the file's basename, without backticks inside the link.
- Links use paths relative to the repository root. To point at lines, use `[file.py:L12-40](src/file.py#L12-L40)`.
- Explanations are short bullets, one line each.
- **[NEW]:** bullet states the file's purpose and key contents. Include a snippet only when it helps.
- **[MODIFY]:** bullets state what changes. Snippets use a `diff` block with only the key part, not the whole file.
- **[DELETE]:** no snippet. Exactly three bullets: why it is removed, the replacement (link, or `tidak ada`), and references to clean up (imports, configuration, documentation, tests).
- Do not add an "Implementation Steps" section. The component order in Changes already carries the sequence.

**Decisions & Risks** — Only technical decisions that are not obvious, at most 4 items. Each item is a bullet with a bold title ending in `<br/>`, then an explanation on a new line indented 2 spaces, without a `-` marker. A decision title reads "Pilih X, bukan Y." with a 1-2 sentence reason. A risk title starts with `Risiko:` and its explanation contains `Mitigasi:`.

**Verification** — An `Otomatis:` bullet holds the exact command and refers to the Scenario numbers from the spec block (for example "Scenario 1a, 1b"). Every Scenario must be covered. Add a `Manual:` bullet only for checks that cannot be automated.

## Display rules

- Use `---` only for frontmatter. Do not use horizontal rules in the body.
- Use a `diff` block for changes to existing code and a language-tagged block for new code.
- Use GitHub alerts (`> [!IMPORTANT]`, `> [!WARNING]`, `> [!CAUTION]`) only for risks or breaking changes that need the user's attention. At most one in a row, never nested, and remove an alert once it is stale.
- Do not use carousels for important content; they render correctly only in some viewers.
- Use tables only for genuinely tabular data, not for Options, Decisions, or Open Questions.
- Use HTML comments (`<!-- ... -->`) only as machine markers: `spec: capability=...`, `STAGE 2 START`, `STAGE 2 END`.

## Changing the format

- Replace the rules in this file and the two templates to adopt a different artifact format.
- Keep the exploration workflow in `SKILL.md` format-agnostic: no step there should require a specific section name, heading, or metadata field.
- If a new format needs different stage semantics, change the workflow deliberately rather than hiding the change in formatting rules.
