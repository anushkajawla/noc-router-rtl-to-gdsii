
set platform "/OpenROAD-flow-scripts/flow/platforms/nangate45"
set pd "physical_design/allocator_v3"

read_liberty "$platform/lib/NangateOpenCellLibrary_typical.lib"
read_db "$pd/results/noc_router_cts_repaired.odb"

set block [ord::get_db_block]

puts "===== POWER AND GROUND NET AUDIT ====="

foreach net [$block getNets] {

    set type [$net getSigType]

    if {$type eq "POWER" || $type eq "GROUND"} {

        puts "NET: [$net getName]"
        puts "TYPE: $type"
        puts "SPECIAL: [$net isSpecial]"
        puts "ITERM COUNT: [llength [$net getITerms]]"
        puts "SPECIAL WIRES: [llength [$net getSWires]]"

        if {[$net getName] ni {VDD VSS}} {

            set count 0

            foreach iterm [$net getITerms] {

                set inst [$iterm getInst]
                set mterm [$iterm getMTerm]

                puts "  CELL: [$inst getName] MASTER: [[$inst getMaster] getName] PIN: [$mterm getName] IO: [$mterm getIoType]"

                incr count

                if {$count >= 8} {
                    break
                }
            }
        }

        puts "------------------------------"
    }
}

puts "===== TIE CELL AVAILABILITY ====="

foreach lib [[ord::get_db] getLibs] {
    foreach master [$lib getMasters] {
        if {[$master getName] in {LOGIC0_X1 LOGIC1_X1}} {
            puts "FOUND: [$master getName]"
        }
    }
}

puts "===== TIE REPAIR COMMAND ====="

help repair_tie_fanout

puts "===== AUDIT COMPLETE ====="
