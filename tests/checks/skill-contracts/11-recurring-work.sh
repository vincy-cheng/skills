# Sourced by 03-skill-contracts.sh. Behavioral cases live in evals/recurring-work/.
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
  awk '/repeated lookup/ {lookup=NR}
       /automation and judgment/ {mixed=NR}
       /fixed command sequence only/ {fixed=NR}
       /multi-step workflow requiring judgment/ {generic=NR}
       END {exit !(lookup && mixed && fixed && generic && lookup < generic && mixed < fixed && fixed < generic)}' "$rules" ||
  bad "recurring work must prefer specific alternatives before a generic skill"

"$G" -Fq 'return only the requested result' "$rules" &&
  "$G" -Fq 'Skill approval never authorizes a companion script' "$rules" ||
  bad "silent exclusions and separate script consent must be explicit"
