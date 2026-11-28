# Day 15 - NoC Router Power Distribution Network

set platform "/OpenROAD-flow-scripts/flow/platforms/nangate45"

puts "===== LOADING PIN PLACEMENT DATABASE ====="

read_lef "$platform/lef/NangateOpenCellLibrary.tech.lef"
read_lef "$platform/lef/NangateOpenCellLibrary.macro.mod.lef"
read_liberty "$platform/lib/NangateOpenCellLibrary_typical.lib"

read_db physical_design/allocator_v3/results/noc_router_pins.odb

puts "===== CREATING POWER NETS ====="

set block [ord::get_db_block]

foreach net_name {VDD VSS} {
    if {[$block findNet $net_name] eq "NULL"} {
        odb::dbNet_create $block $net_name
    }
}

puts "===== LOADING NANGATE45 PDN STRATEGY ====="

source "$platform/grid_strategy-M1-M4-M7.tcl"

puts "===== GENERATING PDN ====="

pdngen

puts "===== SAVING PDN DATABASE ====="

write_db physical_design/allocator_v3/results/noc_router_pdn.odb

puts "===== PDN GENERATION COMPLETE ====="
