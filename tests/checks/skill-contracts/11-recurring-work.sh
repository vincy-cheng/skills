# Sourced by 03-skill-contracts.sh. Behavioral cases live in evals/recurring-work/.
rules=references/recurring-work.md
if [ ! -s "$rules" ]; then
  bad "missing recurring work rules"
else
  for requirement in \
    'at least two independent occurrences' \
    'Exclude retries and simple commands' \
    'Reuse a matching skill' \
    'root fix or regression test' \
    'fixed command sequence | Script' \
    'repeated lookup | Documentation' \
    'judgment | Project skill' \
    'automation and judgment | Script plus project skill' \
    'same workflow for the rest of this session'; do
    "$G" -Fq "$requirement" "$rules" || bad "recurring work rules missing: $requirement"
  done
fi
