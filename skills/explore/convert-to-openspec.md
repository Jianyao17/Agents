# Convert to OpenSpec

Read this only when the user asks to convert the exploration artifact into an OpenSpec change. The conversion is mostly copy and reorganize plus one insertion (the modal verb); it is not a rewrite. Do not alter the meaning of any decision.

## Read the artifact first

Before converting, read the artifact in full and follow [`artefact-format.md`](artefact-format.md) for its structure and labels. Use the section names, frontmatter fields, and spec-block markers defined there; do not invent new ones.

- The frontmatter gives the `change-id` (use it as the change folder name) and the `stage`.
- Stage 1 (`idea-exploration`) has no `Changes` or `Verification` section. Do not invent their content.
- Stage 2 (`impl-detail-exploration`) adds `Approach`, `Changes`, `Decisions & Risks`, and `Verification` between the spec block and Open Questions.
- The spec block is split by its `<!-- spec: capability=... -->` markers; each marker starts one capability.

## Before converting

- Open Questions should be decided or knowingly deferred. Deferred ones go into `design.md`.
- Use the project's existing `openspec/` setup and any custom schema or templates it has. If OpenSpec is not initialized, ask the user to run `openspec init`.
- Create the change under `openspec/changes/<change-id>/`, using `change-id` from the artifact's frontmatter.

## Mapping

| Artifact section | OpenSpec target |
|---|---|
| Why, What Changes | `proposal.md` (Why, What Changes) |
| `spec: capability=...` markers | `proposal.md` Capabilities (New / Modified) |
| Requirements blocks | `specs/<capability>/spec.md`, one file per capability |
| Non-Goals, Solution Options, Decisions & Risks, deferred Open Questions, file list from Changes | `design.md` |
| Changes (order) + Verification | `tasks.md` |

Derive `proposal.md` Impact from What Changes (and Changes, if Stage 2).

## Key rules

- **Capability names.** A capability name is kebab-case in verb-noun or noun form (`user-auth`, `language-detection`) and covers one purpose. If one capability would need the word "dan" in its description, split it into separate capabilities and spec files.
- **Capabilities.** Derive New vs Modified from the operation headings: `ADDED` is New; `MODIFIED`, `REMOVED`, or `RENAMED` is Modified. A capability with both kinds is Modified.
- **Spec headings.** OpenSpec reads structure from the heading levels: `## ADDED/MODIFIED/REMOVED/RENAMED Requirements`, `### Requirement:`, `#### Scenario:`. Keep them exact; a wrong level fails silently.
- **Spec files.** Strip the numbering from headings in the output (`Requirement: 1. Title` becomes `Requirement: Title`, `Scenario: 1a. Name` becomes `Scenario: Name`). Keep heading levels. The artifact states behavior without a modal verb, so insert `SHALL` (or `MUST` for a hard constraint) after the subject of each requirement statement when writing `spec.md`, unless the artifact already includes it (`Sistem dapat ...` becomes `Sistem SHALL dapat ...`). Never renumber the artifact itself.
- **MODIFIED requirements.** Open `openspec/specs/<capability>/spec.md`, copy the full existing requirement block (header through all scenarios), then apply the artifact's changes. Never write a partial block, and keep the header name identical to the existing spec. If the requirement is not truly changing, use ADDED instead.
- **`design.md`:** create only if the change is cross-cutting, adds dependencies, changes data significantly, or carries security, performance, or migration risk. When it is skipped, do not lose open decisions: raise still-open Open Questions to the user and drop historical Non-Goals and Solution Options.
- **`tasks.md`:** from a Stage 2 artifact, build a checklist from Changes and Verification. From a Stage 1 artifact there is no file list, so do not invent tasks; ask the user whether to leave it to the OpenSpec workflow or inspect the code first.

## Finish

- Run `openspec validate <change-id> --strict` and fix any errors.
- Tell the user which files were created, which were skipped and why, and what still needs a decision.
- Leave the original artifact untouched unless asked.
