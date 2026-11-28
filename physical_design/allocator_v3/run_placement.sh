#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "$0")/../.."

PD="physical_design/allocator_v3"

mkdir -p "$PD/logs" "$PD/results" "$PD/reports"

run_stage() {
    local stage="$1"

    echo
    echo "========================================"
    echo "RUNNING: $stage"
    echo "========================================"

    docker run --rm \
        -v "$PWD":/work \
        -w /work \
        --entrypoint /OpenROAD-flow-scripts/tools/install/OpenROAD/bin/openroad \
        openroad/orfs:latest \
        -exit "$PD/scripts/${stage}.tcl" \
        2>&1 | tee "$PD/logs/${stage}.log"

    echo "PASS: $stage"
}

echo "===== PREFLIGHT CHECK ====="

for stage in \
    floorplan \
    place_pins \
    prepare_placement \
    global_placement \
    detailed_placement \
    placement_timing
do
    test -f "$PD/scripts/${stage}.tcl" || {
        echo "Missing script: $stage"
        exit 1
    }
done

if grep -n 'physical_design/optimized/' "$PD/scripts/"*.tcl; then
    echo "ERROR: Old physical design reference found"
    exit 1
fi

docker info --format '{{.ServerVersion}}'

run_stage floorplan
run_stage place_pins
run_stage prepare_placement
run_stage global_placement
run_stage detailed_placement
run_stage placement_timing

echo
echo "========================================"
echo "V3 PLACEMENT AND TIMING COMPLETED"
echo "========================================"
