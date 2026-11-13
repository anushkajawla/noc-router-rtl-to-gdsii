# NoC Router Integration Specification

## 1. Purpose

Integrate the previously developed RTL blocks into a five-port
Network-on-Chip router.

The router accepts flits from its physical input ports, buffers
them in virtual channels, generates routing requests, arbitrates
for output ports, and forwards selected flits through a crossbar.

## 2. Architecture

- Physical input ports: 5
- Virtual channels per input: 2
- Total input virtual channels: 10
- Flit width: 32 bits
- Router coordinates: 2-bit X and Y
- Buffer depth: 4 entries per virtual channel
- Routing algorithm: deterministic XY routing
- Arbitration: round-robin switch allocation
- Switching fabric: 5 x 5 crossbar
- Flow control interface: input valid/ready and output ready

## 3. Port Encoding

| Port | Direction | Encoding |
|------|-----------|----------|
| North | North | 0 |
| South | South | 1 |
| East | East | 2 |
| West | West | 3 |
| Local | Local | 4 |

## 4. Main RTL Blocks

### 4.1 Input Buffers

Five input buffers are instantiated, one for each physical
input port. Each input buffer contains two virtual-channel FIFOs.

The buffer exposes the valid signal and head flit of each VC.

### 4.2 Route Request Unit

The route request unit examines the head flit of every valid VC
and generates a requested output port using XY routing.

### 4.3 Switch Allocator

The switch allocator selects eligible VC requests while enforcing:

- At most one VC grant per physical input per cycle.
- At most one input grant per physical output per cycle.
- Output readiness before a transfer is granted.
- Round-robin arbitration for fairness.

### 4.4 Crossbar

The crossbar forwards the granted input VC data to its selected
physical output.

### 4.5 Buffer Consumption

A buffer is popped only when its VC receives a grant.
The selected VC is derived from the allocator grant.

## 5. Top-Level Interface

The top-level module is `noc_router`.

Inputs:
- `clk`, `rst_n`: clock and active-low reset
- `current_x`, `current_y`: current router coordinates
- `in_valid`: input flit valid signals
- `in_vc`: selected input virtual channel
- `in_data`: input flit data
- `out_ready`: downstream output readiness

Outputs:
- `in_ready`: input buffer acceptance status
- `out_valid`: output flit valid signals
- `out_data`: output flit data

## 6. Current Implementation Scope

The current integration supports single-flit transfers and
header/single-flit route selection.

Route reservation state is not yet implemented. The current
top-level integration ties `route_locked` and `locked_out` to
zero. Consequently, body and tail flits do not yet retain a
previously allocated output route.

A future route reservation tracker is required for correct
multi-flit wormhole packet forwarding.

The implementation uses two virtual channels per input.
Although some module parameters are configurable, the current
input-buffer interface exposes exactly two VCs.

## 7. Verification

The integration testbench checks:

- Local input to East output routing.
- Simultaneous transfers to independent outputs.
- Contention between inputs requesting the same output.
- Output backpressure and transfer resumption.

The router integration test is included in the automated
regression runner.
