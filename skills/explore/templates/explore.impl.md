---
change-id: add-xxx
stage: impl-detail-exploration
updated: YYYY-MM-DD
---
# [Short title]

## Why
[Current condition. Then the problem it creates. Then the desired outcome.]

## What Changes
- [User-facing or behavior change 1]
- [User-facing or behavior change 2]

## Non-Goals
- [Something deliberately left out of scope]

## Solution Options
1. **Option A** (dipilih)<br/>
   [How it works, plus its pros and cons.]
2. **Option B**<br/>
   [Short explanation. Ditolak karena ...]

<!-- spec: capability=capability-name -->
## ADDED Requirements
### Requirement: 1. [Requirement title]
[Observable behavior in Indonesian].

#### Scenario: 1a. [Scenario name]
- **WHEN** [condition]
- **THEN** [testable result]

#### Scenario: 1b. [Scenario name]
- **WHEN** [condition]
- **THEN** [testable result]

<!-- STAGE 2 START -->
## Approach
[One or two short paragraphs describing the technical approach.]

```mermaid
flowchart TD
  A[Start] --> B{Condition?}
  B -- yes --> C[Step 1]
  B -- no --> D[Step 2]
```

## Changes
### [Component A (dependencies first)]
#### [NEW] [new-file.py](src/new-file.py)
- [Purpose of the file]
- [Important contents]

#### [MODIFY] [existing-file.py](src/existing-file.py)
- [Change 1]
- [Change 2]

```diff
-old code
+new code
```

#### [DELETE] [unused-file.py](src/unused-file.py)
- [Why it is removed]
- Pengganti: [replacement file link, or `tidak ada`]
- Referensi yang perlu dibersihkan: [imports, configuration, documentation, tests]

### [Component B]
#### [MODIFY] [other-file.py](src/other-file.py)
- [Change]

## Decisions & Risks
- **Pilih X, bukan Y.**<br/>
  [Reason in 1-2 sentences.]
- **Risiko: [risk description].**<br/>
  Mitigasi: [how to handle it.]

## Verification
- Otomatis: Scenario 1a, 1b → `[test command]`
- Manual: [steps the user must check]
<!-- STAGE 2 END -->

## Open Questions
- **Q1. [Question?]**<br/>
  Rekomendasi: [Suggested answer with a short reason.]<br/>
  Keputusan: [User decision]
- **Q3. [New technical question?]**<br/>
  Rekomendasi: [Suggested answer with a short reason.]<br/>
  Keputusan: belum diputuskan
