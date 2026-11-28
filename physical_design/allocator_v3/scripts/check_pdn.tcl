# Day 15 - PDN Verification

set platform "/OpenROAD-flow-scripts/flow/platforms/nangate45"

read_lef "$platform/lef/NangateOpenCellLibrary.tech.lef"
read_lef "$platform/lef/NangateOpenCellLibrary.macro.mod.lef"
read_liberty "$platform/lib/NangateOpenCellLibrary_typical.lib"

read_db physical_design/allocator_v3/results/noc_router_pdn.odb

puts "===== POWER NET CHECK ====="

set block [ord::get_db_block]

foreach net_name {VDD VSS} {
    set net [$block findNet $net_name]

    if {$net eq "NULL"} {
        error "Missing power net: $net_name"
    }

    puts "Found power net: $net_name"

    set swires [$net getSWires]
    puts "Special wires on $net_name: [llength $swires]"

    if {[llength $swires] == 0} {
        error "No PDN special wires on $net_name"
    }
}

puts "===== PDN CONNECTIVITY CHECK ====="

check_power_grid -net VDD
check_power_grid -net VSS

puts "===== PDN VERIFICATION COMPLETE ====="
