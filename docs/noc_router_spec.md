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

The integrated router supports single-flit and multi-flit packet
forwarding using two virtual channels per physical input.

### 6.1 Flit Types

The two-bit flit type field is located at bits [27:26].

| Type | Encoding | Behavior |
|------|----------|----------|
| HEADER | 00 | Calculates the XY route and establishes a reservation |
| BODY | 01 | Uses the previously reserved output |
| TAIL | 10 | Uses the reserved output and releases it after transfer |
| SINGLE | 11 | Calculates the XY route without establishing a reservation |

The destination coordinates are stored in bits [31:30] (X)
and [29:28] (Y).

### 6.2 Route Reservation

The `route_reservation` module tracks packet ownership per input VC.

- A successfully transferred HEADER reserves its granted output.
- BODY flits continue using the reserved output.
- A successfully transferred TAIL releases the reservation.
- A flit that is not transferred does not change reservation state.
- A VC holding a reservation is allowed to continue using its output.
- Other VCs requesting an already reserved output are blocked.
- Independent VCs may hold reservations for different outputs.
- Reset clears all reservation state.

Reservation state changes only on a successful allocator grant.
This preserves packet routing during output backpressure.

### 6.3 Implementation Limitations

- The current input-buffer interface exposes exactly two VCs.
- The switch allocator uses a two-stage greedy round-robin policy;
  it does not implement maximum matching.
- Route reservation protects output ownership but does not by
  itself guarantee deadlock freedom. The routing and network
  topology assumptions must also be considered.
- The current design uses deterministic XY routing.

## 7. Verification

The integration testbench checks:

- Local input to East output routing.
- Simultaneous transfers to independent outputs.
- Contention between inputs requesting the same output.
- Output backpressure and transfer resumption.

The router integration test is included in the automated
regression runner.
