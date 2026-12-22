#!/usr/bin/env bash
# Restart this app's runtime (backend + vite), managed by OpenSwarm. Use after
# editing `.env`, or whenever the backend must reload code or schema (uvicorn
# runs without --reload on purpose). It returns once every open copy of the
# app is back and answering, or says which copy failed to start and why.

set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASKS="$HERE/.openswarm/asks"
ID="$$-$RANDOM$RANDOM"
mkdir -p "$ASKS"
: > "$ASKS/$ID.restart"
touch "$HERE/.openswarm/asks-waiting"
echo "Restart requested; waiting for OpenSwarm to pick it up..."

answered() {
    if [[ -f "$ASKS/$ID.ok" ]]; then
        cat "$ASKS/$ID.ok"
        rm -f "$ASKS/$ID.ok"
        echo "Boot output lands in .openswarm/terminal.log."
        exit 0
    fi
    if [[ -f "$ASKS/$ID.no" ]]; then
        cat "$ASKS/$ID.no" >&2
        rm -f "$ASKS/$ID.no"
        echo "Boot output lands in .openswarm/terminal.log." >&2
        exit 1
    fi
}

for _ in $(seq 1 120); do
    answered
    [[ -f "$ASKS/$ID.restart" ]] || break
    sleep 0.25
done
if [[ -f "$ASKS/$ID.restart" ]]; then
    rm -f "$ASKS/$ID.restart"
    echo "ERROR: OpenSwarm didn't pick up the restart within 30s. The runtime" >&2
    echo "only runs while the app is open in OpenSwarm. If you're running this app" >&2
    echo "standalone via 'bash run.sh', just Ctrl-C that process and rerun it instead." >&2
    exit 1
fi
echo "Restarting; waiting for the app to come back..."
for _ in $(seq 1 1200); do
    answered
    sleep 0.5
done
echo "ERROR: OpenSwarm did not say within 10 minutes whether the app came back;" >&2
echo "check .openswarm/terminal.log for its boot output." >&2
exit 1
