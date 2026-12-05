#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Test methods defined in Tests/ (CLTTestRunner.swift itself defines none).
defined="$(grep -rhoE 'func test[A-Za-z0-9]+\(' "$ROOT/Tests" --include='*.swift' \
  | sed -E 's/func (test[A-Za-z0-9]+)\(/\1/' | sort)"

# Registrations in the explicit CLT test registry.
registered="$(grep -hoE '"[A-Za-z0-9]+\.test[A-Za-z0-9]+"' "$ROOT/Tests/CLTTestRunner.swift" \
  | sed -E 's/"[A-Za-z0-9]+\.([A-Za-z0-9]+)"/\1/' | sort)"

if [ "$defined" = "$registered" ]; then
  echo "CLT test registration OK: $(printf '%s\n' "$defined" | wc -l | tr -d ' ') tests registered."
else
  echo "ERROR: test methods and CLTTestRunner registrations differ:" >&2
  diff <(printf '%s\n' "$defined") <(printf '%s\n' "$registered") >&2 || true
  exit 1
fi
