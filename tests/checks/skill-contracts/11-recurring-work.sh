# Sourced by 03-skill-contracts.sh. Behavioral cases live in evals/recurring-work/.
rules=references/recurring-work.md
if [ ! -s "$rules" ]; then
  bad "missing recurring work rules"
else
  for requirement in \
    'at least two independent occurrences' \
    'Exclude retries and simple commands' \
    'Never suggest during nested calls' \
    'Recommend using the existing skill' \
    'Never propose a duplicate' \
    'root fix or regression test' \
    'fixed command sequence | Script' \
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
