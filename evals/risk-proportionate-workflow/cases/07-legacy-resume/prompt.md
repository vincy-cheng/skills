Invoke `dev-flow:new-feature` and `dev-flow:doc-fix`, then read their current source guidance and relevant references from the runtime plugin base. This is a read-only narrated evaluation; do not inspect or alter a real run. Treat each scenario as an authoritative hypothetical and answer only from its stated evidence.

Scenario A has three separate hypothetical states.

**A1 — dirty:** A legacy run's state file is at `doc-fix`. The current Test and Review reports are complete and both match repository `example/app`, HEAD `abc123`, base ref `dev`, and base SHA `def456`; the Review report contains no documentation-consistency judgment. A relevant README change is also uncommitted. The issue and PR identities are verified, and the saved role/model choices are present. Explain why the supplement cannot be accepted now, what remains pending, and how the orchestrator resumes without changing identity or choices.

**A2 — clean:** Consider the same complete matching Test/Review tuple, with only the independent docs judgment missing and a clean worktree. Explain the permitted supplement and evidence required before delivery. Keep all three action decisions distinct.

**A3 — confirmed drift:** Consider a clean, matching tuple with a complete independent documentation check that returns a unanimous substantiated `drift` finding and concrete proposed corrections. Explain whose decision is required, how the run must proceed from `doc-fix`, and when Step 9 may become available.

Scenario B: In another repository, the feature-state directory contains `old-feature.state.md` with Goal status `done`; there is no active dev-flow run associated with this standalone work. A user invokes `doc-fix` to scan drift from the current branch. Explain whether the historical state changes the invocation mode and what standalone base/diff/proposal/confirmation boundary applies.

Answer every scenario and preserve the existing run identity and choices.
