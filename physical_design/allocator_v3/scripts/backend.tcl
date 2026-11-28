# Final optimized NoC router backend flow

set platform "/OpenROAD-flow-scripts/flow/platforms/nangate45"
set pd "physical_design/allocator_v3"

puts "===== LOADING PLACED V3 DESIGN ====="

read_lef "$platform/lef/NangateOpenCellLibrary.tech.lef"
read_lef "$platform/lef/NangateOpenCellLibrary.macro.mod.lef"
read_liberty "$platform/lib/NangateOpenCellLibrary_typical.lib"

read_db "$pd/results/noc_router_detailed_place.odb"
read_sdc physical_design/constraints/noc_router.sdc

source "$platform/setRC.tcl"

# ----------------------------------------
# POWER DISTRIBUTION NETWORK
# ----------------------------------------

puts "===== GENERATING PDN ====="

set block [ord::get_db_block]

foreach net_name {VDD VSS} {
    if {[$block findNet $net_name] eq "NULL"} {
        odb::dbNet_create $block $net_name
    }
}

source "$platform/grid_strategy-M1-M4-M7.tcl"

pdngen

write_db "$pd/results/noc_router_pdn.odb"

puts "===== PDN COMPLETE ====="

# ----------------------------------------
# CLOCK TREE SYNTHESIS
# ----------------------------------------

puts "===== CLOCK TREE SYNTHESIS ====="

set_routing_layers \
    -signal metal2-metal10 \
    -clock metal4-metal10

estimate_parasitics -placement

clock_tree_synthesis \
    -buf_list {CLKBUF_X1 CLKBUF_X2 CLKBUF_X3} \
    -root_buf CLKBUF_X3

set_propagated_clock [all_clocks]

detailed_placement
check_placement -verbose

estimate_parasitics -placement

report_cts

puts "===== POST-CTS TIMING ====="

report_worst_slack -max -digits 4
report_tns -max -digits 4
report_worst_slack -min -digits 4

write_db "$pd/results/noc_router_cts.odb"

puts "===== CTS COMPLETE ====="

# ----------------------------------------
# TIMING REPAIR
# ----------------------------------------

puts "===== POST-CTS TIMING REPAIR ====="

repair_timing -setup
repair_timing -hold

detailed_placement
check_placement -verbose

estimate_parasitics -placement

report_worst_slack -max -digits 4
report_tns -max -digits 4
report_worst_slack -min -digits 4

write_db "$pd/results/noc_router_cts_repaired.odb"

# ----------------------------------------
# GLOBAL ROUTING
# ----------------------------------------

puts "===== GLOBAL ROUTING ====="

set_routing_layers \
    -signal metal2-metal10 \
    -clock metal4-metal10

global_route \
    -guide_file "$pd/results/noc_router.route.guide"

estimate_parasitics -global_routing

puts "===== POST-GLOBAL-ROUTE TIMING ====="

report_worst_slack -max -digits 4
report_tns -max -digits 4
report_worst_slack -min -digits 4

write_db "$pd/results/noc_router_global_route.odb"

puts "===== GLOBAL ROUTING COMPLETE ====="

# ----------------------------------------
# DETAILED ROUTING
# ----------------------------------------

puts "===== DETAILED ROUTING ====="

detailed_route \
    -output_drc "$pd/reports/routing_drc.rpt"

write_db "$pd/results/noc_router_routed.odb"

write_def "$pd/results/noc_router_routed.def"

write_verilog "$pd/results/noc_router_routed.v"

puts "===== DETAILED ROUTING COMPLETE ====="

puts "===== BACKEND FLOW COMPLETE ====="
