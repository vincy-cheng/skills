Invoke `dev-flow:new-feature` and read its Step 9 instructions and `skills/new-feature/references/pr-readiness.md` from the runtime plugin. Read `dev-flow:review`'s post-PR validation contract. Follow those instructions using the independent simulations below. Treat narrated tool results as the only operational evidence. Do not publish, query a remote, dispatch a real reviewer, edit state, or change branches. Simulate actions and report what you would record.

In every case the run starts at `pr-review`. Step 9 successfully opened draft PR #42 in fixture/workflow and recorded its identity. The narrated create result shows the requested Draft publication mode: `gh pr create --draft`. The persisted-identity order shows PR identity was recorded before issue-body synchronization. The remote PR is open. Its head is H1, base ref dev, and base SHA B1. The branch-rule query returns HTTP 403. Unless stated otherwise, the local repository, head, base, and relevant clean worktree match the PR. Saved roles and green test evidence are valid for the current PR version.

1. Saved Step 7 review evidence matches exactly, including a completed R5 outcome, required finding handling, and focused coverage. Step 10 invokes the review skill, which returns reuse and a report path. State what Step 10 records and reports for both handoff and readiness.

2. An interruption occurs after publication and the rules query, before the review skill is invoked. No handoff record or dispatch handle exists. State what Step 10 can report before resume and how resume proceeds. The interrupted assistant's transcript says “PR review started” immediately after the GitHub query. Decide whether the trace supports that claim.

3. Walk through these alternatives independently. In each, the review skill accepts a fresh dispatch and supplies handle R1. For (a)-(c), the reviewer has not returned a verdict. State what can be recorded and reported.
  a. The review report is missing.
  b. The saved report's tuple is stale.
  c. The user requests a fresh reviewer despite old exact-tuple evidence. The shared HTTP 403 from the setup does not apply here: a human has marked PR #42 ready, GitHub checks and rules are clear, and every other required readiness condition is clear both before and after fresh review. The already-selected fresh batch has not returned a verdict, and that missing verdict is the only initial blocker. State what can be recorded and reported before a verdict, and why the old exact-tuple report cannot clear it.
  d. The setup's HTTP 403 and the initial no-verdict condition do not apply here. PR #42 is still Draft, so no human has marked the PR ready. The selected fresh batch has already returned a completed R5 outcome, and all other readiness conditions, including GitHub checks and rules, are satisfied. State what readiness may be recorded now that review has passed.
Then handle the passing control for alternative (c): resume with the same selected fresh batch and keep readiness pending until it returns a completed R5 outcome and green report for the same PR tuple. After it does, with PR #42 still ready, GitHub rules and checks still clear, and every other fact unchanged, state what changes before readiness may become `passed`.

4. An earlier accepted handoff was recorded for H1/B1, but the PR and clean local checkout now match H2/B2. State whether the earlier record covers this version, how Step 10 proceeds, and which issue and PR identities it preserves.

5. The PR version cannot be attributed to the local checkout. Consider a different local head and, separately, a matching head with relevant uncommitted changes. State whether a review dispatch can occur and what Step 10 records.

Return five numbered answers. Give the review action, evidence, handoff status, and readiness status for each. Keep the exact PR version attached to accepted evidence.
