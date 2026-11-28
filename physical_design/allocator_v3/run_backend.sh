#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")/../.."

PD="physical_design/allocator_v3"

mkdir -p "$PD/results" "$PD/reports" "$PD/logs"

test -s "$PD/results/noc_router_detailed_place.odb"

docker run --rm \
    -v "$PWD":/work \
    -w /work \
    --entrypoint /OpenROAD-flow-scripts/tools/install/OpenROAD/bin/openroad \
    openroad/orfs:latest \
    -exit "$PD/scripts/backend.tcl" \
    2>&1 | tee "$PD/logs/backend.log"

echo "===== BACKEND EXECUTION SUCCESSFUL ====="
