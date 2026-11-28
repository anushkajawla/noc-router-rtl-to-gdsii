# Day 16 - Post-Placement Timing Analysis

set platform "/OpenROAD-flow-scripts/flow/platforms/nangate45"

puts "===== LOADING PLACED DESIGN ====="

read_lef "$platform/lef/NangateOpenCellLibrary.tech.lef"
read_lef "$platform/lef/NangateOpenCellLibrary.macro.mod.lef"
read_liberty "$platform/lib/NangateOpenCellLibrary_typical.lib"

read_db physical_design/allocator_v3/results/noc_router_detailed_place.odb

read_sdc physical_design/constraints/noc_router.sdc
source "$platform/setRC.tcl"

puts "===== ESTIMATING PLACEMENT PARASITICS ====="

estimate_parasitics -placement

puts "===== TIMING CHECK ====="

report_checks \
    -path_delay max \
    -group_path_count 5 \
    -fields {slew cap fanout input_pins}

puts "===== TIMING SUMMARY ====="

report_worst_slack -max
report_tns -max
report_worst_slack -min

puts "===== TIMING ANALYSIS COMPLETE ====="
