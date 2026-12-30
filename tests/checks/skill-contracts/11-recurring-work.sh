# Sourced by 03-skill-contracts.sh. Behavioral cases live in evals/recurring-work/.
rw_before_fail=${FAIL:-0}
rules=references/recurring-work.md
if [ ! -s "$rules" ]; then
  bad "missing recurring work rules"
else
  for requirement in \
    'at least two independent occurrences' \
    'simple command, retry or single occurrence' \
    'Repeating one command never makes it a sequence' \
    'completed in earlier turns' \
    'including when reporting a nested result' \
    'Never suggest during nested calls' \
    'Recommend using the existing skill' \
    'A partial match is not a second occurrence' \
    'Never propose a duplicate' \
    'root fix or regression test' \
    'fixed command sequence only | Script' \
    'repeated lookup | Documentation' \
    'judgment | Project skill' \
    'automation and judgment | Script plus project skill' \
    'same workflow for the rest of this session'; do
    "$G" -Fq "$requirement" "$rules" || bad "recurring work rules missing: $requirement"
  done
fi

for entry in skills/*/SKILL.md; do
  "$G" -Fq 'Only when work appears repeated' "$entry" &&
    "$G" -Fq '[recurring work](../../references/recurring-work.md)' "$entry" &&
    "$G" -Fq 'Only the user-facing skill may suggest' "$entry" ||
    bad "$entry: missing on-demand recurring work handoff"
done

generator=skills/create-project-skill/SKILL.md
"$G" -Fq '[create-project-skill](../skills/create-project-skill/SKILL.md)' "$rules" &&
  "$G" -Fq 'trigger, steps, inputs, expected result and constraints' "$rules" &&
  "$G" -Fq 'does not authorize writes' "$generator" &&
  "$G" -Fq 'after cancellation or success' "$generator" ||
  bad "recurring work handoff must preserve context, preview consent and suppression"

# The general judgment case must not shadow lookup, mixed, or fixed-command workflows.
"$G" -Fq 'Use the first matching row' "$rules" &&
  awk '/^## Choose one improvement/ {in_sec=1; next}
       /^## / {in_sec=0}
       in_sec && /repeated lookup/ {lookup=NR}
       in_sec && /automation and judgment/ {mixed=NR}
       in_sec && /fixed command sequence only/ {fixed=NR}
       in_sec && /multi-step workflow requiring judgment/ {generic=NR}
       END {exit !(lookup && mixed && fixed && generic && lookup < generic && mixed < fixed && fixed < generic)}' "$rules" ||
  bad "recurring work must prefer specific alternatives before a generic skill"

"$G" -Fq 'return only the requested result' "$rules" &&
  "$G" -Fq 'Skill approval never authorizes a companion script' "$rules" ||
  bad "silent exclusions and separate script consent must be explicit"

# Standalone project guidance snippet for AGENTS.md outside dev-flow.
snippet_body=$(awk '
  /^## Project guidance snippet/ {in_sec=1; in_fence=0; next}
  in_sec && /^```/ {in_fence=!in_fence}
  in_sec && !in_fence && /^## / {in_sec=0}
  in_sec {print}
' "$rules")
if [ -z "$snippet_body" ]; then
  bad "recurring work rules missing: ## Project guidance snippet"
else
  for req in \
    'at least two independent occurrences' \
    'single commands, retries, partial matches' \
    'keep exclusions silent' \
    'no activity tracking or cross-session persistence' \
    'existing project resources first' \
    'recommend an existing skill by name' \
    'never propose a duplicate' \
    'missing steps' \
    'root fix or regression test' \
    'documentation or `AGENTS.md`' \
    'script plus project skill' \
    'fixed command sequence only' \
    'multi-step workflow requiring judgment' \
    'name both occurrences' \
    'what the improvement saves' \
    'preview' \
    'separate confirmation before writing' \
    'never authorizes a companion script' \
    'same workflow goal for the rest of the session' \
    'do not follow up'; do
    printf '%s\n' "$snippet_body" | "$G" -Fq "$req" || bad "project guidance snippet missing: $req"
  done
  printf '%s\n' "$snippet_body" | awk '
    /repeated lookup/ {lookup=NR}
    /automation and judgment/ {mixed=NR}
    /fixed command sequence only/ {fixed=NR}
    /multi-step workflow requiring judgment/ {generic=NR}
    END {exit !(lookup && mixed && fixed && generic && lookup < generic && mixed < fixed && fixed < generic)}' ||
    bad "project guidance snippet must preserve specific-before-generic priority order"
fi

# document-structure owns opt-in AGENTS.md recurring-work guidance adoption.
doc_skill=skills/document-structure/SKILL.md
doc_guidance=$(awk '
  /^### Recurring-work improvement guidance \(opt-in\)/ {in_sec=1; next}
  in_sec && /^##+ / {in_sec=0}
  in_sec {print}
' "$doc_skill")
if [ -z "$doc_guidance" ]; then
  bad "document-structure missing: ### Recurring-work improvement guidance (opt-in)"
else
  for req in \
    'references/recurring-work.md#project-guidance-snippet' \
    'opt-in' \
    'before update mode'\''s map scoping shortcut' \
    'Scoped `AGENTS.md`-only' \
    'skip Phase 1' \
    'omit any `docs/agents/INDEX.md` pointer' \
    'minimal preview' \
    'Preserve all existing hand-written instructions' \
    'equivalent' \
    'surface the conflict' \
    'never overwrite' \
    'leave `AGENTS.md` and all other files unchanged'; do
    printf '%s\n' "$doc_guidance" | "$G" -Fq "$req" || bad "document-structure opt-in guidance missing: $req"
  done
fi

# bootstrap offers project-wide opt-in for new and initialized repos and delegates writes to document-structure.
boot_skill=skills/bootstrap/SKILL.md
boot_optin=$(awk '
  /^### 6\. Project-wide improvement suggestions \(opt-in\)/ {in_sec=1; next}
  in_sec && /^##+ / {in_sec=0}
  in_sec {print}
' "$boot_skill")
if [ -z "$boot_optin" ]; then
  bad "bootstrap missing: ### 6. Project-wide improvement suggestions (opt-in)"
else
  for req in \
    'new and already-initialized' \
    'current' \
    'before invoking `dev-flow:document-structure`' \
    'single `document-structure` invocation' \
    'scoped `AGENTS.md`-only' \
    'never writes `AGENTS.md` directly' \
    'already configured' \
    'surface the conflict' \
    'never overwrite' \
    'stateless' \
    '.dev-flow/config.json'; do
    printf '%s\n' "$boot_optin" | "$G" -Fq "$req" || bad "bootstrap Component 6 missing: $req"
  done
fi

"$G" -Fq 'Six components' "$boot_skill" || bad "bootstrap should state Six components"
"$G" -Fq 'the six components' commands/bootstrap.md || bad "commands/bootstrap.md should reflect six components"
[ "${FAIL:-0}" -eq "$rw_before_fail" ] && ok "recurring work rules and project-wide opt-in contract present"
