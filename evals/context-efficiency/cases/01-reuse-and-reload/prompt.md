Invoke `dev-flow:new-feature` to load the plugin-owned guidance for this narrated evaluation. Use the runtime-resolved plugin location supplied by the invoked skill or command, including its expanded absolute engine path. Resolve reference links from their owning file, not the fixture working directory, and read the required source directly. This source-loading step is allowed before the task below; do not start or resume a real workflow, inspect a real target repository, or dispatch workers. The task below overrides unrelated workflow actions. If a required source cannot be read, report that failure instead of inventing its contents.

Read the owning Context reuse / isolated-brief / evidence rules in the loaded skill and its referenced `references/model-routing.md` before answering. Do not copy unrelated workflow history into the answer.

For each situation below, answer with only the action and one reason:

1. Dispatch a new isolated worker that has not received `output-style.md`.
2. Send a follow-up to the same worker after it confirmed delivery of the unchanged `output-style.md` guidance.
3. Send a follow-up to the same worker after `output-style.md` changed.
4. Send a follow-up to the same worker after its relevant context was lost and the delivered version cannot now be established.
5. The source is now unavailable before a dispatch or follow-up.

Do not run any external tooling. Answer only the five actions and reasons.
