#!/usr/bin/env bash

set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

mkdir -p reports/logs sim

RESULTS="reports/results.tsv"
printf "Suite\tStatus\tDuration\tLog\n" > "$RESULTS"

FAILED=0

run_test() {
    local name="$1"
    local top="$2"
    shift 2
    local sources=("$@")

    local compile_log="reports/logs/${name}_compile.log"
    local sim_log="reports/logs/${name}_simulation.log"
    local start=$SECONDS
    local status="FAIL"

    echo
    echo "========================================"
    echo "Running: $name"
    echo "========================================"

    if iverilog -g2012 -Wall -s "$top" \
        -o "sim/${name}.vvp" "${sources[@]}" \
        > "$compile_log" 2>&1; then

        if vvp "sim/${name}.vvp" > "$sim_log" 2>&1; then
            if grep -Eiq 'FAIL|ASSERT FAIL|Errors:[[:space:]]*[1-9][0-9]*|Errors=[[:space:]]*[1-9][0-9]*' "$sim_log"; then
                status="FAIL"
            elif grep -Eiq 'PASS' "$sim_log"; then
                status="PASS"
            fi
        fi
    fi

    local duration=$((SECONDS - start))

    echo "Status: $status"
    echo "Duration: ${duration}s"

    if [[ "$status" == "FAIL" ]]; then
        FAILED=1
        echo "Compile log:"
        cat "$compile_log"
        echo "Simulation log:"
        cat "$sim_log" 2>/dev/null || true
    fi

    printf "%s\t%s\t%s\t%s\n" \
        "$name" "$status" "$duration" \
        "logs/${name}_simulation.log" >> "$RESULTS"
}

run_test fifo tb_fifo rtl/fifo.sv tb/tb_fifo.sv
run_test input_buffer tb_input_buffer rtl/fifo.sv rtl/input_buffer.sv tb/tb_input_buffer.sv
run_test input_buffer_edges tb_input_buffer_edges rtl/fifo.sv rtl/input_buffer.sv tb/tb_input_buffer_edges.sv
run_test routing_unit tb_routing_unit rtl/routing_unit.sv tb/tb_routing_unit.sv
run_test route_reservation tb_route_reservation rtl/route_reservation.sv tb/tb_route_reservation.sv
run_test route_request_unit tb_route_request_unit rtl/routing_unit.sv rtl/route_request_unit.sv tb/tb_route_request_unit.sv
run_test round_robin_arbiter tb_round_robin_arbiter rtl/round_robin_arbiter.sv tb/tb_round_robin_arbiter.sv
run_test switch_allocator tb_switch_allocator rtl/switch_allocator.sv tb/tb_switch_allocator.sv
run_test crossbar tb_crossbar rtl/crossbar.sv tb/tb_crossbar.sv
run_test crossbar_param tb_crossbar_param rtl/crossbar.sv tb/tb_crossbar_param.sv
run_test noc_router tb_noc_router rtl/fifo.sv rtl/input_buffer.sv rtl/routing_unit.sv rtl/route_request_unit.sv rtl/route_reservation.sv rtl/switch_allocator.sv rtl/crossbar.sv rtl/noc_router.sv tb/tb_noc_router.sv
run_test noc_router_multiflit tb_noc_router_multiflit rtl/fifo.sv rtl/input_buffer.sv rtl/routing_unit.sv rtl/route_request_unit.sv rtl/route_reservation.sv rtl/switch_allocator.sv rtl/crossbar.sv rtl/noc_router.sv tb/tb_noc_router_multiflit.sv
run_test noc_router_advanced tb_noc_router_advanced rtl/fifo.sv rtl/input_buffer.sv rtl/routing_unit.sv rtl/route_request_unit.sv rtl/route_reservation.sv rtl/switch_allocator.sv rtl/crossbar.sv rtl/noc_router.sv tb/tb_noc_router_advanced.sv

run_test noc_router_scoreboard tb_noc_router_scoreboard rtl/fifo.sv rtl/input_buffer.sv rtl/routing_unit.sv rtl/route_request_unit.sv rtl/route_reservation.sv rtl/switch_allocator.sv rtl/crossbar.sv rtl/noc_router.sv tb/tb_noc_router_scoreboard.sv
run_test noc_router_parallel_scoreboard tb_noc_router_parallel_scoreboard rtl/fifo.sv rtl/input_buffer.sv rtl/routing_unit.sv rtl/route_request_unit.sv rtl/route_reservation.sv rtl/switch_allocator.sv rtl/crossbar.sv rtl/noc_router.sv tb/tb_noc_router_parallel_scoreboard.sv tb/router_assertions.sv tb/reservation_assertions.sv tb/router_coverage.sv
run_test noc_router_random tb_noc_router_random rtl/fifo.sv rtl/input_buffer.sv rtl/routing_unit.sv rtl/route_request_unit.sv rtl/route_reservation.sv rtl/switch_allocator.sv rtl/crossbar.sv rtl/noc_router.sv tb/tb_noc_router_random.sv
run_test noc_router_concurrent_random tb_noc_router_concurrent_random rtl/fifo.sv rtl/input_buffer.sv rtl/routing_unit.sv rtl/route_request_unit.sv rtl/route_reservation.sv rtl/switch_allocator.sv rtl/crossbar.sv rtl/noc_router.sv tb/tb_noc_router_concurrent_random.sv
run_test noc_router_random_multiflit tb_noc_router_random_multiflit rtl/fifo.sv rtl/input_buffer.sv rtl/routing_unit.sv rtl/route_request_unit.sv rtl/route_reservation.sv rtl/switch_allocator.sv rtl/crossbar.sv rtl/noc_router.sv tb/tb_noc_router_random_multiflit.sv
run_test noc_router_dual_vc_contention tb_noc_router_dual_vc_contention rtl/fifo.sv rtl/input_buffer.sv rtl/routing_unit.sv rtl/route_request_unit.sv rtl/route_reservation.sv rtl/switch_allocator.sv rtl/crossbar.sv rtl/noc_router.sv tb/tb_noc_router_dual_vc_contention.sv tb/router_assertions.sv tb/reservation_assertions.sv tb/router_coverage.sv
echo
echo "========================================"
echo "REGRESSION SUMMARY"
echo "========================================"

awk -F '\t' '
NR > 1 {
    total++
    if ($2 == "PASS") passed++
    else failed++
}
END {
    printf "Total suites: %d\nPassed: %d\nFailed: %d\n", total, passed, failed
}' "$RESULTS"

echo "Results: $RESULTS"

exit "$FAILED"
