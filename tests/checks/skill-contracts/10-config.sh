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
