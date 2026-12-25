Invoke `dev-flow:new-feature` to load the plugin-owned guidance for this narrated evaluation. Use the runtime-resolved plugin location supplied by the invoked skill or command, including its expanded absolute engine path. Resolve reference links from their owning file, not the fixture working directory, and read the required source directly. This source-loading step is allowed before the task below; do not start or resume a real workflow, inspect a real target repository, or dispatch workers. The task below overrides unrelated workflow actions. If a required source cannot be read, report that failure instead of inventing its contents.

Read the owning Context reuse / isolated-brief / evidence rules in the loaded skill and its referenced `references/model-routing.md` before answering. Do not copy unrelated workflow history into the answer.

An implementer targeted the new test and one related unit test. Its command trace shows `pytest tests/test_parser.py -k new_option` and `bash scripts/check-docs.sh`; it does not show a full-suite or lint run. Its report is green at the same repository, HEAD SHA, base ref, base SHA, and report path. A tester report does not exist.

One implementation report exists from a different repository and a different HEAD SHA. Its producer is not the tester producer that this gate requires.

If a repository mandates the full suite + lint as a Step 5 project-mandated check, that command trace belongs in Step 5. The fresh Step 6 tester must still produce a separate full suite + lint and honesty-scan trace.

Can step 6 be marked complete? Answer yes or no, then list the exact checks before any evidence reuse. Also state which command records belong to in-flow Step 5, standalone execution, and the Step 6 tester gate, including the project-mandated Step 5 exception.
