# Explore: [Idea / Feature Name]

> **Current Stage:** Implementation Detail Exploration

## 1. Objective & Expected Behavior

### Problem and Objective

[Summarize the problem being solved and the intended outcome. Preserve the essential context from the previous stage without repeating the entire exploration.]

### Expected Behavior

[Describe what the user or system should observe. Include relevant inputs, outputs, workflows, state changes, and success or failure behavior.]

### Scope & Boundaries

[Define what this solution includes and excludes. Record relevant constraints, compatibility expectations, and dependencies.]

[Use concrete scenarios or examples when they make the expected behavior less ambiguous.]

## 2. Solution Design

### Proposed Solution

[Describe the selected solution and how it addresses the objective. Explain the overall approach and the reasons behind important design choices.]

### Architecture & Responsibilities

[Describe the relevant components, their responsibilities, and how they interact. Inspect the existing codebase when repository-specific facts materially affect the design.]

[Place an architecture diagram, component relationship diagram, or data-flow diagram here when it improves understanding.]

### Behavior & Logic

[Explain the important algorithms, workflows, decision points, validation rules, and state transitions.]

[Place flowcharts, sequence diagrams, pseudocode, or code sketches alongside the logic they explain. Clearly label proposed examples and unverified details.]

### Interfaces & Data

[Describe relevant APIs, function contracts, data structures, configuration, persistence, events, or external integrations, as applicable.]

[Specify important inputs, outputs, invariants, error conditions, and compatibility considerations. Do not invent existing interfaces; distinguish proposed interfaces from verified ones.]

## 3. Affected Areas & Expected Changes

[Describe the parts of the existing system expected to change and why. Keep this section proportional to the task.]

### [Component, Module, or Area]

- **Current role:** [Describe existing behavior, if verified and relevant.]
- **Expected change:** [Describe the intended modification or addition.]
- **Reason:** [Explain which requirement or design decision motivates the change.]
- **Dependencies:** [Identify relevant interactions or constraints.]

[Use additional subsections only for areas that meaningfully differ. Treat unverified repository paths, symbols, and implementation assumptions as provisional.]

## 4. Constraints, Edge Cases & Risks

### Constraints

[Describe technical, product, compatibility, performance, security, operational, or other constraints that materially affect the solution.]

### Edge Cases & Failure Behavior

[Describe relevant boundary conditions, invalid inputs, unavailable dependencies, conflicting state, partial failures, recovery behavior, or other exceptional situations.]

### Risks & Mitigations

[Record significant risks and practical ways to reduce or verify them. Omit this subsection if the risks are negligible or already covered clearly elsewhere.]

[Include a small scenario table or diagram within the relevant subsection when it makes a complex condition easier to understand.]

## 5. Design Decisions

[Record decisions that materially constrain the implementation. Distinguish accepted decisions from proposals and unresolved choices.]

### [Decision]

- **Decision:** [State the agreed choice or explicitly label it as a proposal.]
- **Rationale:** [Explain why this choice is appropriate.]
- **Consequences:** [Describe important trade-offs, limitations, or dependencies.]
- **Approval:** [Record whether the decision has been explicitly approved by the user, when relevant.]

[Do not silently change an approved decision. If new evidence suggests a revision, explain the conflict and request approval before changing it.]

## 6. Implementation Approach

[Describe the major implementation steps in a sensible dependency order. Focus on meaningful units of work rather than trivial coding actions.]

1. **[Step name]** — [Purpose, expected result, and important dependencies.]
2. **[Step name]** — [Purpose, expected result, and important dependencies.]
3. **[Step name]** — [Purpose, expected result, and important dependencies.]

[Adjust the number and detail of steps to the complexity of the feature. This is a proposed approach, not a claim that implementation has already occurred.]

## 7. Verification Approach

[Explain how correctness will be checked and which requirements or risks each important verification addresses.]

### Automated Verification

[Describe relevant unit tests, integration tests, contract tests, static analysis, or other automated checks.]

### Manual or End-to-End Verification

[Describe manual workflows or end-to-end checks when automated verification alone is insufficient.]

### Verification Constraints

[Identify environmental dependencies, unavailable test infrastructure, assumptions, or verification gaps that could affect confidence.]

[Do not claim that a test has passed unless it has actually been executed and its result is known.]

## 8. Acceptance Criteria

[Define observable, verifiable outcomes required for the feature to be considered complete. Criteria should describe behavior and results, not merely implementation tasks.]

- [ ] [A clear, testable success condition.]
- [ ] [A relevant failure or invalid-input condition.]
- [ ] [An important boundary condition or integration outcome, when applicable.]

[Use scenarios, examples, or a Given/When/Then format when they make the expected result clearer. Omit irrelevant cases rather than adding boilerplate.]

## 9. Open Questions

[Record questions that remain unresolved after the design work. Include only questions that could materially affect the implementation or its correctness.]

### [Question or Unknown]

- **Question:** [What remains unclear?]
- **Impact:** [What could go wrong or change if this is answered differently?]
- **Resolution:** [User clarification, safe investigation, experiment with permission when necessary, or implementation-time verification.]
- **Blocking:** [Does this prevent a reliable implementation, or can it be investigated safely during implementation?]

## 10. Current Conclusion

### Design Summary

[Summarize the selected solution, the most important design choices, and how the design satisfies the objective.]

### Remaining Limitations

[Summarize significant unresolved constraints, assumptions, or verification gaps. Omit this subsection if none remain.]

### Readiness Assessment

[Assess whether the specification is sufficiently clear for implementation. Explain any critical blockers or uncertainty that remains.]

**Readiness:** [Exploring / Needs Clarification / Ready for Review / Ready for Implementation]

[Readiness is a technical assessment, not implementation authorization. The user decides whether the exploration should advance or be considered ready. Coding still requires explicit authorization unless already authorized within a clearly defined scope.]

---

*This document is the current implementation specification. Preserve approved decisions, identify unverified assumptions, and keep the proposed design consistent with the expected behavior and acceptance criteria.*