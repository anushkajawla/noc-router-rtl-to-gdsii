# NoC Router - OpenROAD Initialization
# Technology: Nangate45

set platform "/OpenROAD-flow-scripts/flow/platforms/nangate45"

set tech_lef "$platform/lef/NangateOpenCellLibrary.tech.lef"
set cell_lef "$platform/lef/NangateOpenCellLibrary.macro.mod.lef"
set liberty "$platform/lib/NangateOpenCellLibrary_typical.lib"

set netlist "synthesis/allocator_v3/noc_router_v3_openroad.v"
set sdc "physical_design/constraints/noc_router.sdc"

puts "===== LOADING TECHNOLOGY ====="

read_lef $tech_lef
read_lef $cell_lef
read_liberty $liberty

puts "===== LOADING NETLIST ====="

read_verilog $netlist
link_design noc_router

puts "===== LOADING TIMING CONSTRAINTS ====="

read_sdc $sdc

puts "===== DESIGN SUMMARY ====="

set block [ord::get_db_block]
set inst_count [llength [$block getInsts]]
set net_count [llength [$block getNets]]

puts "Top module: noc_router"
puts "Instances: $inst_count"
puts "Nets: $net_count"

puts "===== INITIALIZATION COMPLETE ====="
