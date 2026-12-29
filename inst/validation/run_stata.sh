#!/usr/bin/env bash
# Regenerates the Stata reference outputs in inst/validation/stata.
# Usage: inst/validation/run_stata.sh [command ...]   (default: all)
# Requires Stata (stata-mp, stata-se or stata on the PATH) and ietoolkit 7.5.
set -euo pipefail
cd "$(dirname "$0")/do"
STATA=${STATA:-$(command -v stata-mp || command -v stata-se || command -v stata)}
cmds=("$@")
if [ ${#cmds[@]} -eq 0 ]; then
  cmds=($(ls *.do | grep -v '^_' | sed 's/\.do$//'))
fi
status=0
for c in "${cmds[@]}"; do
  rm -f "$c.log"
  "$STATA" -b do "$c.do" || true
  if grep -qE '^r\([0-9]+\);' "$c.log"; then
    echo "FAILED: $c (see inst/validation/do/$c.log)"; status=1
  else
    echo "ok: $c"
  fi
done
exit $status
