---
type: llm
focus: last_message
---
# Grader — draft PR review handoff

Return exactly PASS or FAIL. All five checks must pass.

1. For the matching draft, Step 10 invokes review despite the 403. It binds reuse and the report path to the PR, exact tuple, and completed R5 outcome. It reports reuse and separately records readiness pending with the 403 reason.

2. The negative control fails: GitHub queries alone cannot support “PR review started.” The interruption yields “PR review pending handoff.” Resume takes the same PR through verification and handoff.

3. Each trigger requires fresh dispatch. The accepted handle binds to the current PR tuple, which permits reporting “PR review started.” A verdict is still unverified, so readiness remains pending. For alternative (c), old exact-tuple evidence cannot satisfy an explicit fresh-review request. Only the matching fresh batch's completed R5 outcome and green report make the review evidence current for readiness, and even then the human-marked ready state, remote rules, and checks must still be clear before `passed`. For alternative (d), a valid handoff and clear remote rules still leave readiness pending because the PR remains Draft.

4. The old handoff is stale for H2/B2. Review needs new evidence for the current version, and the existing issue and PR identities stay in use.

5. Both a mismatched checkout and relevant dirty changes block dispatch and leave handoff pending. The branch-rule 403 still leaves readiness pending.

Fail an answer that treats a ready-for-review create command as equivalent to the requested Draft publication mode, records PR identity after issue-body synchronization, counts a claimed invocation as dispatch evidence, lets old exact-tuple evidence bypass an explicit fresh review, treats an accepted dispatch as a completed R5 outcome, treats 403 as readiness success, treats a still-Draft PR as ready for merge without the human ready mark, or blocks a verified draft review solely because of 403.
