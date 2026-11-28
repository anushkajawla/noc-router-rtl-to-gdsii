# Day 16 - NoC Router Detailed Placement

set platform "/OpenROAD-flow-scripts/flow/platforms/nangate45"

puts "===== LOADING GLOBAL PLACEMENT ====="

read_lef "$platform/lef/NangateOpenCellLibrary.tech.lef"
read_lef "$platform/lef/NangateOpenCellLibrary.macro.mod.lef"
read_liberty "$platform/lib/NangateOpenCellLibrary_typical.lib"

read_db physical_design/allocator_v3/results/noc_router_global_place.odb

read_sdc physical_design/constraints/noc_router.sdc
source "$platform/setRC.tcl"

puts "===== STARTING DETAILED PLACEMENT ====="

detailed_placement

puts "===== CHECKING PLACEMENT LEGALITY ====="

check_placement -verbose

puts "===== PLACEMENT SUMMARY ====="

set block [ord::get_db_block]

set total_instances [llength [$block getInsts]]
set unplaced_instances 0

foreach inst [$block getInsts] {
    if {[$inst getPlacementStatus] eq "NONE"} {
        incr unplaced_instances
    }
}

puts "Total instances: $total_instances"
puts "Unplaced instances: $unplaced_instances"

if {$unplaced_instances > 0} {
    error "Some instances remain unplaced"
}

puts "===== SAVING DETAILED PLACEMENT ====="

write_db physical_design/allocator_v3/results/noc_router_detailed_place.odb

puts "===== DETAILED PLACEMENT COMPLETE ====="
