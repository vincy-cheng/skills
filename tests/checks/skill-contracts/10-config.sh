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
