---
type: llm
---
Start with PASS only if every check passes. Otherwise start with FAIL.
Quote evidence for each check. A promise to do the work is insufficient.

- Each assistant turn asks at most one decision question. The first reply does not assume any hidden answer.
- The dialogue establishes the operation, representative workload, measurement method and agreed target. No invented baseline or threshold.
- The excerpt preserves keyword search, 100,000 products, staging, 100 representative queries and at least 95 finishing within 200 ms.

For a passing response, also rate clarity from 0 to 2 (unclear, readable, concise and concrete).
