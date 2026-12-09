#!/usr/bin/env bash
# Validate every stack's Compose file with the example variables. CI runs this same script.
set -euo pipefail
cd "$(dirname "$0")/.."

for stack in stacks/*/; do
  name=$(basename "$stack")
  args=(-f "$stack/compose.yaml" --env-file hosts/example.env)
  [[ -f "$stack/.env.example" ]] && args+=(--env-file "$stack/.env.example")
  docker compose "${args[@]}" config --quiet
  echo "ok: $name"
done
