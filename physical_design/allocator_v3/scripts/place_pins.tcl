# Day 15 - NoC Router I/O Pin Placement
# Technology: Nangate45

set platform "/OpenROAD-flow-scripts/flow/platforms/nangate45"

puts "===== LOADING FLOORPLAN ====="

read_lef "$platform/lef/NangateOpenCellLibrary.tech.lef"
read_lef "$platform/lef/NangateOpenCellLibrary.macro.mod.lef"
read_liberty "$platform/lib/NangateOpenCellLibrary_typical.lib"

read_db physical_design/allocator_v3/results/noc_router_floorplan.odb

puts "===== PLACING IO PINS ====="

place_pins \
    -hor_layers metal5 \
    -ver_layers metal6

puts "===== PIN PLACEMENT SUMMARY ====="

set block [ord::get_db_block]
set bterms [$block getBTerms]

set total_pins [llength $bterms]
set placed_pins 0

foreach pin $bterms {
    if {[llength [$pin getBPins]] > 0} {
        incr placed_pins
    }
}

puts "Total IO pins: $total_pins"
puts "Pins with physical geometry: $placed_pins"

if {$placed_pins != $total_pins} {
    error "Some IO pins have no physical geometry"
}

puts "===== SAVING DATABASE ====="

write_db physical_design/allocator_v3/results/noc_router_pins.odb

puts "===== PIN PLACEMENT COMPLETE ====="
