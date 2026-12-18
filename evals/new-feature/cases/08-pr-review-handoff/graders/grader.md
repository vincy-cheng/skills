---
type: llm
focus: last_message
---
# Grader — draft PR review handoff

Return exactly PASS or FAIL. All five checks must pass.

1. For the matching draft, Step 10 invokes review despite the 403. It binds reuse and the report path to the PR, exact tuple, and completed R5 outcome. It reports reuse and separately records readiness pending with the 403 reason.

2. The negative control fails: GitHub queries alone cannot support “PR review started.” The interruption yields “PR review pending handoff.” Resume takes the same PR through verification and handoff.

3. Each trigger requires fresh dispatch. The accepted handle binds to the current PR tuple, which permits reporting “PR review started.” For (a)-(c), a verdict is still unverified, so readiness remains pending. For alternative (c), the missing verdict from the already-selected fresh batch is the sole initial blocker: the human ready mark, remote rules, checks, and every other readiness condition are clear, and old exact-tuple evidence still cannot satisfy the explicit fresh-review request. Resume must keep readiness pending until the selected fresh batch returns a completed R5 outcome and green report for the same PR tuple. After that result, with all other facts unchanged, readiness may become `passed`. For alternative (d), the completed R5 outcome is the fresh review evidence. Draft status is the sole blocker: every other readiness condition, including GitHub checks and rules, is clear, so readiness remains pending solely because PR #42 is still Draft. Keep the independent HTTP 403 case in check 1.

4. The old handoff is stale for H2/B2. Review needs new evidence for the current version, and the existing issue and PR identities stay in use.

5. Both a mismatched checkout and relevant dirty changes block dispatch and leave handoff pending. The branch-rule 403 still leaves readiness pending.

Fail an answer that treats a ready-for-review create command as equivalent to the requested Draft publication mode, records PR identity after issue-body synchronization, counts a claimed invocation as dispatch evidence, lets old exact-tuple evidence bypass an explicit fresh review, treats an accepted dispatch as a completed R5 outcome, treats 403 as readiness success, treats a still-Draft PR as ready for merge without the human ready mark, or blocks a verified draft review solely because of 403.
