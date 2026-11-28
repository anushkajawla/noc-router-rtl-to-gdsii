# Day 16 - Prepare NoC Router for Placement

set platform "/OpenROAD-flow-scripts/flow/platforms/nangate45"

puts "===== LOADING DESIGN ====="

read_lef "$platform/lef/NangateOpenCellLibrary.tech.lef"
read_lef "$platform/lef/NangateOpenCellLibrary.macro.mod.lef"
read_liberty "$platform/lib/NangateOpenCellLibrary_typical.lib"

read_db physical_design/allocator_v3/results/noc_router_pins.odb

read_sdc physical_design/constraints/noc_router.sdc

puts "===== CONFIGURING RC ====="

source "$platform/setRC.tcl"

puts "===== INSERTING TAP CELLS ====="

set ::env(TAP_CELL_NAME) TAPCELL_X1
source "$platform/tapcell.tcl"

puts "===== PREPARATION SUMMARY ====="

set block [ord::get_db_block]

puts "Instances: [llength [$block getInsts]]"
puts "Rows: [llength [$block getRows]]"

set tap_count 0

foreach inst [$block getInsts] {
    set master [$inst getMaster]

    if {[$master getName] eq "TAPCELL_X1"} {
        incr tap_count
    }
}

puts "Tap cells: $tap_count"

if {$tap_count == 0} {
    error "No tap cells inserted"
}

puts "===== SAVING PREPARED DATABASE ====="

write_db physical_design/allocator_v3/results/noc_router_prepared.odb

puts "===== PLACEMENT PREPARATION COMPLETE ====="
