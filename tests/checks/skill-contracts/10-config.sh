# Sourced from the skill-contract dispatcher.
if python3 -B tests/test_config_resolver.py; then
  ok "configuration resolver"
else
  bad "configuration resolver"
fi
