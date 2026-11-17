# NoC Router — Synthesis Results

## Design

- Top module: noc_router
- Physical ports: 5
- Virtual channels per input: 2
- Total input virtual channels: 10
- Flit width: 32 bits
- FIFO depth: 4
- Routing: Deterministic XY
- Target library: Nangate45, typical corner

## Verification

- Regression suites: 19/19 PASS
- Generic synthesis structural problems: 0
- Mapped netlist structural problems: 0

## Generic Synthesis

- Tool: Yosys 0.68+post
- Generic cell count: 11,616

## Nangate45 Technology Mapping

- Mapped standard-cell area: 18,177.376 um^2
- Mapped netlist: synthesis/netlists/noc_router_nangate45.v
- Netlist size: approximately 1.4 MB
- Library: NangateOpenCellLibrary_typical.lib

## Physical Design

Pending:
- Floorplanning
- Placement
- Clock-tree synthesis
- Global and detailed routing
- Timing analysis
- Final GDSII

## Notes

The mapped area is the sum of standard-cell library areas,
not the final floorplan or die area.

Timing, power, and physical-design metrics have not yet
been measured.
