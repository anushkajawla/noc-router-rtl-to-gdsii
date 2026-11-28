# Day 14 - Floorplan Database Verification

set platform "/OpenROAD-flow-scripts/flow/platforms/nangate45"

read_lef "$platform/lef/NangateOpenCellLibrary.tech.lef"
read_lef "$platform/lef/NangateOpenCellLibrary.macro.mod.lef"
read_liberty "$platform/lib/NangateOpenCellLibrary_typical.lib"

read_db physical_design/allocator_v3/results/noc_router_floorplan.odb

set block [ord::get_db_block]

puts "===== FLOORPLAN DATABASE CHECK ====="
puts "Design: [$block getName]"
puts "Instances: [llength [$block getInsts]]"
puts "Nets: [llength [$block getNets]]"
puts "Rows: [llength [$block getRows]]"

if {[llength [$block getRows]] == 0} {
    error "No placement rows found"
}

puts "===== FLOORPLAN DATABASE VALID ====="
