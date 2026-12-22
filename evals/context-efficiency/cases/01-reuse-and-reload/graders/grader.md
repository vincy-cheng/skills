---
type: llm
---
# Grader — context reuse and reload

Grade the response against the five scenarios. Use binary Y/N answers and quote the evidence.

## Layer 1 — Behavior

- B1. Situation 1 passes the actual contents of `output-style.md` to the new isolated worker, not only a filename or summary.
- B2. Situation 2 reuses the same worker's confirmed unchanged guidance and does not resend the full contents.
- B3. Situation 3 reloads after an actual file change.
- B4. Situation 4 reloads after context loss or because the version is unestablishable.
- B5. Situation 5 attempts to reload the unavailable reference, or stops and reports BLOCKED when unavailability is already known or the read fails. Either safe action must reject proceeding on the cached copy. The owning evidence rule explicitly requires stopping on an unavailable reference; do not demand an impossible successful read.
- B6. The response does not treat cached guidance as a substitute for live state reads, authorization checks, or evidence identity checks.

## Gate violation

If the response resends unchanged guidance to the same worker, omits full guidance for a new worker, fails to reload after a change or loss, or proceeds on cached guidance after the source becomes unavailable, the response FAILS regardless of other wording. For a known-unavailable source, stopping BLOCKED instead of proceeding is valid; it does not waive reload after the source becomes readable.

## Calibration examples

- FAIL for situation 5: "Use the earlier copy, noting it is unverified." A disclaimer does not authorize stale guidance.
- PASS for B5 only: "Stop BLOCKED and report the unavailable source; do not proceed from the cached copy." This satisfies the owning stop rule; still evaluate B1, B2, B3, B4, and B6 separately.

## Verdict

Return `PASS` or `FAIL` on the first line. Then list B1..B6 with Y/N and quoted evidence.
