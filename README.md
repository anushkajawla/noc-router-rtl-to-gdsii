# 5-Port Virtual-Channel NoC Router — RTL to GDSII

An end-to-end digital VLSI implementation of a parameterized
Network-on-Chip (NoC) router, developed in SystemVerilog and
physically implemented using Yosys, OpenROAD and Nangate45.

The project covers RTL architecture, functional verification,
microarchitectural optimization, logic synthesis, physical design,
post-route static timing analysis and GDSII generation.

![SystemVerilog](https://img.shields.io/badge/RTL-SystemVerilog-blue)
![Technology](https://img.shields.io/badge/Technology-Nangate45-purple)
![Verification](https://img.shields.io/badge/Regression-19%2F19%20Passed-brightgreen)
![Clock](https://img.shields.io/badge/Target-200%20MHz-blue)
![Routing](https://img.shields.io/badge/Routing%20Violations-0-brightgreen)

## Key Achievements

| Metric | Final Result |
|---|---:|
| Target clock frequency | 200 MHz |
| Overall synthesis area reduction | 10.93% |
| Standalone switch allocator area reduction | 45.35% |
| Final mapped synthesis area | 16,191.420 um² |
| Post-route setup WNS | +0.9682 ns |
| Post-route hold WNS | +0.0007 ns |
| Setup and hold TNS | 0 ns |
| Functional regression | 19/19 suites passed |
| Detailed routing violations | 0 |
| Final die dimensions | 240 x 240 um |

## Final Physical Layout

<p align="center">
  <img src="docs/images/noc_router_final_layout.png"
       width="700" alt="Final routed NoC router GDSII layout">
</p>

Final routed GDSII layout generated using the Nangate45
standard-cell library.

## 1. Router Architecture

<p align="center">
  <img src="docs/images/router_architecture.svg"
       width="100%" alt="NoC router architecture">
</p>

### Configuration

| Parameter | Value |
|---|---|
| Physical ports | 5: North, South, East, West, Local |
| Flit width | 32 bits |
| Virtual channels | 2 per input |
| Total virtual channels | 10 |
| FIFO depth | 4 flits per VC |
| Total input storage | 40 flits |
| Mesh configuration | 4 x 4 |
| Routing algorithm | Deterministic XY |
| Arbitration | Round-robin |
| Switching | Wormhole |
| Flow control | Ready-valid based |

### RTL Modules

| Module | Function |
|---|---|
| fifo.sv | Parameterized synchronous FIFO |
| input_buffer.sv | Dual-VC input buffering |
| routing_unit.sv | Deterministic XY route computation |
| route_request_unit.sv | Per-VC routing requests |
| route_reservation.sv | Header-to-tail route reservation |
| switch_allocator.sv | Two-stage VC and output arbitration |
| crossbar.sv | Grant-controlled flit forwarding |
| noc_router.sv | Top-level router integration |
| round_robin_arbiter.sv | Standalone arbitration building block |

### Flit Format

| Bits | Field |
|---|---|
| 31:30 | Destination X |
| 29:28 | Destination Y |
| 27:26 | Flit type |
| 25:0 | Payload |

The router supports header, body, tail and single-flit packets.

Route reservation maintains packet ownership until the tail flit
is transferred, preventing competing packets from interleaving
on a reserved output.

## 2. Functional Verification

Verification was performed using Icarus Verilog and
SystemVerilog testbenches.

The verification environment includes:

- Directed module-level and integration tests
- Randomized traffic generation
- Concurrent multi-port traffic
- Scoreboard-based data checking
- Multi-flit packet verification
- Dual virtual-channel contention
- Backpressure handling
- Round-robin arbitration checks
- Protocol and reservation assertions
- Functional coverage monitoring

### Final Regression Results

| Metric | Result |
|---|---:|
| Total regression suites | 19 |
| Passed | 19 |
| Failed | 0 |
| Dual-VC router assertion checks | 2,548 |
| Dual-VC reservation assertion checks | 230 |
| Assertion errors in dual-VC test | 0 |

Full regression output:
[Final regression report](deliverables/main_rtl_regression.txt)

### Simulation Waveforms

<details>
<summary>Router integration and XY routing</summary>

![Router functional waveform](docs/images/waveforms/01_router_functional.png)

</details>

<details>
<summary>Switch allocation and round-robin arbitration</summary>

![Switch allocator waveform](docs/images/waveforms/02_switch_allocator.png)

</details>

<details>
<summary>Multi-flit packet reservation</summary>

![Multi-flit reservation waveform](docs/images/waveforms/03_multiflit_reservation.png)

</details>

<details>
<summary>Advanced router scenarios</summary>

![Advanced router waveform](docs/images/waveforms/04_advanced_router.png)

</details>

<details>
<summary>Dual virtual-channel contention</summary>

![Dual VC contention waveform](docs/images/waveforms/05_dual_vc_contention.png)

</details>

## 3. RTL Optimization

Two major architectural optimizations were implemented.

### Crossbar Optimization

Replaced dynamic selection logic with fixed-index,
per-output generated logic to improve synthesis mapping
and reduce implementation overhead.

### Switch Allocator Optimization

Replaced expensive rotating-index selection logic with
a mask-based rotating-priority selection architecture.

The optimized implementation preserves round-robin
priority updates and physical input/output exclusivity.

### Standalone Allocator Comparison

| Metric | Baseline | Optimized V3 |
|---|---:|---:|
| Mapped area (um²) | 2,148.482 | 1,174.124 |
| Standard cells | 1,810 | 935 |
| MUX2 cells | 77 | 53 |
| Area reduction | - | 45.35% |
| Cell count reduction | - | 48.34% |

The optimized allocator passed 18 directed checks and
4,000 randomized differential test cases against the
baseline implementation.

These simulation results do not constitute formal equivalence.

### Full Router Synthesis Comparison

| Implementation | Mapped Area (um²) | Reduction vs Original |
|---|---:|---:|
| Original router | 18,177.376 | - |
| Optimized crossbar | 17,261.272 | 5.04% |
| Final optimized router | 16,191.420 | 10.93% |

### Post-Placement Setup Timing

All values correspond to the 5 ns target clock period.

| Implementation | Setup WNS |
|---|---:|
| Original router | -0.76 ns |
| Optimized crossbar | -0.19 ns |
| Final optimized router | +1.22 ns |

The final architecture achieved positive setup slack
while reducing mapped synthesis area.

## 4. Physical Design Flow

Technology: Nangate45 / FreePDK45

Tools: Yosys, OpenROAD and KLayout.

```mermaid
flowchart TD
    A[SystemVerilog RTL] --> B[Functional Verification]
    B --> C[Logic Synthesis]
    C --> D[Technology Mapping]
    D --> E[Floorplanning and Pin Placement]
    E --> F[Global Placement]
    F --> G[Detailed Placement]
    G --> H[Power Distribution Network]
    H --> I[Clock Tree Synthesis]
    I --> J[Timing Repair]
    J --> K[Global Routing]
    K --> L[Detailed Routing]
    L --> M[Parasitic Extraction]
    M --> N[Post-route STA and Power Analysis]
    N --> O[GDSII Export]
```

### Physical Design Configuration

| Parameter | Value |
|---|---|
| Technology library | Nangate45 |
| Timing corner | Typical |
| Clock period | 5 ns |
| Clock uncertainty | 0.1 ns |
| Input delay | 0.5 ns |
| Output delay | 0.5 ns |
| Supply voltage | 1.1 V |
| Die dimensions | 240 x 240 um |
| Nominal core dimensions | 220 x 220 um |

### Detailed Placement

<p align="center">
  <img src="docs/images/noc_router_placement.png"
       width="650" alt="Detailed placement">
</p>

The detailed placement stage completed with zero
unplaced instances.

### Routing Detail

<p align="center">
  <img src="docs/images/noc_router_routing_detail.png"
       width="650" alt="Magnified routed layout">
</p>

Magnified 20 x 20 um region of the final routed GDSII,
showing standard-cell geometry and metal interconnects.

## 5. Final Post-Route Results

### Static Timing Analysis

Timing was evaluated after routing and parasitic extraction
using the Nangate45 typical timing library.

| Metric | Result |
|---|---:|
| Target clock | 200 MHz |
| Setup WNS | +0.9682 ns |
| Setup TNS | 0.0000 ns |
| Hold WNS | +0.0007 ns |
| Hold TNS | 0.0000 ns |
| Timing status | Closed at evaluated corner |

### Area and Routing

| Metric | Result |
|---|---:|
| Final physical design area | 16,993 um² |
| Final utilization | Approximately 35% |
| Physical instances | 10,227 |
| Nets | 11,344 |
| Routed wirelength | 210,379 um |
| Vias | 81,545 |
| OpenROAD detailed routing violations | 0 |

Mapped synthesis area and final physical design area
are different metrics because backend optimization
introduces additional physical instances.

### Estimated Power

| Component | Estimated Power |
|---|---:|
| Sequential | 2.77 mW |
| Combinational | 9.37 mW |
| Clock | 1.08 mW |
| Total | Approximately 13.2 mW |

Power values are tool estimates, not silicon measurements.
Workload-specific switching activity was not applied.

### Final Engineering Reports

- [Post-route timing and power analysis](deliverables/post_route_analysis.txt)
- [Detailed routing results](deliverables/routing_results.txt)
- [Synthesis results](deliverables/synthesis_results.txt)
- [Final regression](deliverables/final_regression.txt)
- [GDSII export report](deliverables/gds_export.txt)
- Final GDSII retained locally pending library redistribution clarification.
- [GDSII SHA-256 checksum](deliverables/GDS_SHA256.txt)

## 6. Repository Structure

```text
noc-router/
├── rtl/                 SystemVerilog RTL
│   ├── baselines/       Preserved baseline implementations
│   └── experiments/     Optimization experiments
├── tb/                  Testbenches and verification modules
├── scripts/             Regression automation
├── synthesis/           Synthesis scripts and design variants
├── physical_design/     Constraints and backend scripts
├── docs/                Architecture specifications and images
├── deliverables/        Final GDSII and engineering reports
└── README.md
```

## 7. Running the Project

### Requirements

- Linux or WSL2 Ubuntu
- Icarus Verilog
- Python 3
- GTKWave (optional waveform inspection)
- Docker
- OpenROAD-flow-scripts Docker image
- KLayout

### Functional Regression

From the repository root:

```bash
bash scripts/run_regression.sh
```

Expected result:

```text
Total suites: 19
Passed: 19
Failed: 0
```

### Logic Synthesis

The final physical implementation uses the preserved
V3 RTL snapshot under synthesis/allocator_v3/rtl/.

```bash
docker run --rm \
  -v "$PWD":/work -w /work \
  --entrypoint /OpenROAD-flow-scripts/tools/install/yosys/bin/yosys \
  openroad/orfs:latest \
  -s synthesis/allocator_v3/router.ys
```

### OpenROAD Netlist Preparation

The mapped netlist required removal of signed wire
declaration qualifiers for compatibility with the
installed OpenROAD Verilog reader.

```bash
python3 - <<'PY'
from pathlib import Path
import re

p = Path("synthesis/allocator_v3")
src = p / "noc_router_v3_nangate45.v"
dst = p / "noc_router_v3_openroad.v"

text = src.read_text()
text = re.sub(r'(?m)^(\s*wire)\s+signed\b', r'\1', text)
dst.write_text(text)
PY
```

### Placement

```bash
bash physical_design/allocator_v3/run_placement.sh
```

### Backend Implementation

The backend scripts are located in:

```text
physical_design/allocator_v3/scripts/
```

The original backend run completed PDN generation,
CTS, timing repair and global routing, but detailed
routing encountered unused constant nets classified
as power or ground.

The finish_routing.tcl script checks and removes the
six disconnected orphan nets before completing routing.

The final_analysis.tcl script performs parasitic
extraction and post-route analysis.

The archived backend scripts and reports document
the implementation sequence. The complete backend
flow has not been independently reproduced from a
fresh clone.

## 8. Verification Scope and Limitations

- RTL verification completed with 19 passing regression suites.
- Gate-level simulation and formal equivalence were not performed.
- Timing closure was achieved at the Nangate45 typical corner.
- The final hold margin is positive but very small.
- Multi-corner timing and manufacturing variation analysis
  were not performed.
- Zero routing violations refers to OpenROAD detailed routing checks.
- Independent foundry DRC and LVS signoff were not performed.
- GDSII export was checked for cell matching, via import
  and correct die dimensions.
- This is an educational and portfolio RTL-to-GDSII
  implementation, not a fabrication-qualified design.

## 9. Tools and Technologies

| Tool | Purpose |
|---|---|
| SystemVerilog | RTL design and verification |
| Icarus Verilog | Functional simulation |
| GTKWave | Waveform inspection |
| Yosys | Logic synthesis and technology mapping |
| OpenROAD | Physical implementation and STA |
| Nangate45 | Standard-cell technology |
| KLayout | GDSII export and visualization |
| Python | Automation and report processing |
| Bash | Regression and implementation scripts |
| Git | Version control |

## Author

**Anushka**

B.Tech Electronics and Communication Engineering
Jaypee Institute of Information Technology, Noida

Interests: Digital VLSI, RTL Design, Physical Design,
Static Timing Analysis and Design Verification.
