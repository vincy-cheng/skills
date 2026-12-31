# Sourced from the skill-contract dispatcher.
if python3 -B tests/test_config_resolver.py; then
  ok "configuration resolver"
else
  bad "configuration resolver"
fi

if "$G" -q '## Resume across configuration changes' evals/antigravity/README.md; then
  ok "configuration resume scenarios are discoverable"
else
  bad "missing configuration resume scenarios"
fi

if "$G" -Fq 'skills/config/SKILL.md' commands/config.md &&
   "$G" -Fq '$ARGUMENTS' commands/config.md &&
   "$G" -Fq 'dev-flow:config' skills/bootstrap/SKILL.md &&
   "$G" -Fq 'never seed local roles' skills/bootstrap/SKILL.md &&
   "$G" -Fq 'models discover' skills/config/SKILL.md &&
   "$G" -Fq 'explicit confirmation' skills/config/SKILL.md &&
   "$G" -Fq 'symlink' skills/config/SKILL.md &&
   "$G" -Fq '## Configuration edit probes' evals/antigravity/README.md; then
  ok "config wrapper, discovery, bootstrap inheritance and write guards"
else
  bad "config integration or edit safeguards missing"
fi

native_contract=1
for entry in skills/new-feature/references/state-fields.md skills/execute-tasks/SKILL.md skills/test/SKILL.md skills/review/SKILL.md; do
  "$G" -Fq 'native:<tier>' "$entry" || native_contract=0
done
if [ "$native_contract" = 1 ] &&
   "$G" -Fq 'Tester: native:flash' references/model-routing.md &&
   "$G" -Fq 'Tester: native:flash' evals/antigravity/README.md; then
  ok "Antigravity Roles accept saved native tiers across all role gates"
else
  bad "missing native tier record or resume contract"
fi

ag_pin_contract=1
for entry in references/model-routing.md skills/new-feature/references/state-fields.md skills/execute-tasks/SKILL.md skills/test/SKILL.md skills/review/SKILL.md; do
  "$G" -Fq 'antigravity:<exact-model>' "$entry" || ag_pin_contract=0
done
if [ "$ag_pin_contract" = 1 ]; then
  ok "Antigravity exact model pinning documented across routing and role gates"
else
  bad "missing antigravity:<exact-model> pinning contract"
fi
