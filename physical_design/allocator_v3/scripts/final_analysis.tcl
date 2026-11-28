
set platform "/OpenROAD-flow-scripts/flow/platforms/nangate45"
set pd "physical_design/allocator_v3"

puts "===== LOADING FINAL ROUTED DESIGN ====="

read_liberty "$platform/lib/NangateOpenCellLibrary_typical.lib"

read_db "$pd/results/noc_router_routed.odb"

read_sdc physical_design/constraints/noc_router.sdc

source "$platform/setRC.tcl"

set_propagated_clock [all_clocks]

# ----------------------------------------
# PARASITIC EXTRACTION
# ----------------------------------------

puts "===== EXTRACTING ROUTED PARASITICS ====="

extract_parasitics \
    -ext_model_file "$platform/rcx_patterns.rules"

write_spef "$pd/results/noc_router_final.spef"

read_spef "$pd/results/noc_router_final.spef"

puts "===== PARASITIC EXTRACTION COMPLETE ====="

# ----------------------------------------
# FINAL STATIC TIMING ANALYSIS
# ----------------------------------------

puts "===== FINAL SETUP TIMING ====="

report_checks \
    -path_delay max \
    -group_path_count 5 \
    -fields {slew cap fanout input_pins} \
    -digits 4

puts "===== FINAL HOLD TIMING ====="

report_checks \
    -path_delay min \
    -group_path_count 5 \
    -digits 4

puts "===== FINAL TIMING SUMMARY ====="

report_worst_slack -max -digits 4
report_tns -max -digits 4
report_worst_slack -min -digits 4
report_tns -min -digits 4

# ----------------------------------------
# POWER AND AREA
# ----------------------------------------

puts "===== FINAL POWER ESTIMATION ====="

report_power

puts "===== FINAL DESIGN AREA ====="

report_design_area

# ----------------------------------------
# PHYSICAL CHECKS
# ----------------------------------------

puts "===== FINAL PLACEMENT CHECK ====="

check_placement -verbose

puts "===== FINAL POWER GRID CHECK ====="

check_power_grid -net VDD
check_power_grid -net VSS

puts "===== ROUTING CONNECTIVITY ====="

if {[design_is_routed]} {
    puts "PASS: Design is routed"
} else {
    puts "WARNING: Design contains unrouted connections"
}

set block [ord::get_db_block]

puts "===== FINAL DESIGN STATISTICS ====="

puts "Instances: [llength [$block getInsts]]"
puts "Nets: [llength [$block getNets]]"
puts "Die area: [$block getDieArea]"
puts "Core area: [$block getCoreArea]"

write_db "$pd/results/noc_router_final.odb"

puts "===== FINAL ANALYSIS COMPLETE ====="
