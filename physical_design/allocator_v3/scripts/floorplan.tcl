# Day 14 - Initial NoC Router Floorplan

source physical_design/allocator_v3/scripts/init_design.tcl

puts "===== INITIALIZING FLOORPLAN ====="

# Die: 240 x 240 um
# Core: 220 x 220 um with 10 um margins
initialize_floorplan \
    -die_area {0 0 240 240} \
    -core_area {10 10 230 230} \
    -site FreePDK45_38x28_10R_NP_162NW_34O

puts "===== CREATING TRACKS ====="

source /OpenROAD-flow-scripts/flow/platforms/nangate45/make_tracks.tcl

puts "===== FLOORPLAN SUMMARY ====="

set block [ord::get_db_block]
set die_area [$block getDieArea]
set core_area [$block getCoreArea]

puts "Die area: $die_area"
puts "Core area: $core_area"
puts "Instances: [llength [$block getInsts]]"

puts "===== SAVING FLOORPLAN ====="

write_db physical_design/allocator_v3/results/noc_router_floorplan.odb

puts "===== FLOORPLAN COMPLETE ====="
