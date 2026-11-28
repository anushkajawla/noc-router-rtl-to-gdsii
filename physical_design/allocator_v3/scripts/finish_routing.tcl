
set platform "/OpenROAD-flow-scripts/flow/platforms/nangate45"
set pd "physical_design/allocator_v3"

puts "===== LOADING REPAIRED CTS DATABASE ====="

read_liberty "$platform/lib/NangateOpenCellLibrary_typical.lib"

read_db "$pd/results/noc_router_cts_repaired.odb"

read_sdc physical_design/constraints/noc_router.sdc

source "$platform/setRC.tcl"

set_propagated_clock [all_clocks]

set block [ord::get_db_block]

# ----------------------------------------
# REMOVE UNUSED CONSTANT NETS
# ----------------------------------------

puts "===== REMOVING ORPHAN CONSTANT NETS ====="

set removed 0

foreach name {
    crossbar_inst/one_
    crossbar_inst/zero_
    route_request_inst/one_
    route_request_inst/zero_
    route_reservation_inst/one_
    route_reservation_inst/zero_
} {
    set net [$block findNet $name]

    if {$net eq "NULL"} {
        puts "Already absent: $name"
        continue
    }

    set iterms [llength [$net getITerms]]
    set bterms [llength [$net getBTerms]]
    set swires [llength [$net getSWires]]
    set wire [$net getWire]

    if {$iterms == 0 &&
        $bterms == 0 &&
        $swires == 0 &&
        $wire eq "NULL" &&
        ![$net isSpecial] &&
        [$net getSigType] in {POWER GROUND}} {

        odb::dbNet_destroy $net

        incr removed

        puts "REMOVED: $name"

    } else {
        error "Unsafe to remove connected net: $name"
    }
}

puts "Total orphan nets removed: $removed"

# ----------------------------------------
# VERIFY POWER CONNECTIONS
# ----------------------------------------

puts "===== REFRESHING POWER CONNECTIONS ====="

global_connect

check_power_grid -net VDD
check_power_grid -net VSS

write_db "$pd/results/noc_router_cts_clean.odb"

# ----------------------------------------
# GLOBAL ROUTING
# ----------------------------------------

puts "===== GLOBAL ROUTING ====="

set_routing_layers \
    -signal metal2-metal10 \
    -clock metal4-metal10

global_route \
    -guide_file "$pd/results/noc_router_clean.route.guide"

estimate_parasitics -global_routing

puts "===== GLOBAL ROUTE TIMING ====="

report_worst_slack -max -digits 4
report_tns -max -digits 4
report_worst_slack -min -digits 4

write_db "$pd/results/noc_router_global_route_clean.odb"

# ----------------------------------------
# DETAILED ROUTING
# ----------------------------------------

puts "===== DETAILED ROUTING ====="

detailed_route \
    -output_drc "$pd/reports/routing_drc.rpt"

write_db "$pd/results/noc_router_routed.odb"

write_def "$pd/results/noc_router_routed.def"

write_verilog "$pd/results/noc_router_routed.v"

puts "===== ROUTING COMPLETE ====="
