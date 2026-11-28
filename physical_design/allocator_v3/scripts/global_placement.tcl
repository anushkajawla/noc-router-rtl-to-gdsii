# Day 16 - NoC Router Global Placement

set platform "/OpenROAD-flow-scripts/flow/platforms/nangate45"

puts "===== LOADING PREPARED DATABASE ====="

read_lef "$platform/lef/NangateOpenCellLibrary.tech.lef"
read_lef "$platform/lef/NangateOpenCellLibrary.macro.mod.lef"
read_liberty "$platform/lib/NangateOpenCellLibrary_typical.lib"

read_db physical_design/allocator_v3/results/noc_router_prepared.odb

read_sdc physical_design/constraints/noc_router.sdc
source "$platform/setRC.tcl"

puts "===== STARTING GLOBAL PLACEMENT ====="

global_placement \
    -density 0.40 \
    -timing_driven

puts "===== GLOBAL PLACEMENT SUMMARY ====="

set block [ord::get_db_block]

puts "Instances: [llength [$block getInsts]]"

set placed_count 0

foreach inst [$block getInsts] {
    if {[$inst getPlacementStatus] ne "NONE"} {
        incr placed_count
    }
}

puts "Instances with placement status: $placed_count"

puts "===== SAVING GLOBAL PLACEMENT ====="

write_db physical_design/allocator_v3/results/noc_router_global_place.odb

puts "===== GLOBAL PLACEMENT COMPLETE ====="
