# Route Reservation Specification

## 1. Purpose

Track output ownership for multi-flit wormhole packets.
A packet retains its allocated output from its HEADER through
its BODY flits until its TAIL is successfully transferred.

## 2. Architecture

- Physical input ports: 5
- Virtual channels per input: 2
- Total reservation entries: 10
- Flit width: 32 bits
- Output port encoding: same as the router integration
- Reservation granularity: one reservation per input VC

## 3. Flit Encoding

The flit type is encoded in bits [27:26].

| Type | Encoding | Reservation action |
|------|----------|--------------------|
| HEADER | 00 | Acquire the granted output |
| BODY | 01 | Retain the existing output |
| TAIL | 10 | Release the output after transfer |
| SINGLE | 11 | No reservation |

## 4. Reservation Rules

1. A HEADER acquires a reservation only when its VC is granted.
2. The granted output is stored in `locked_out`.
3. A locked VC continues requesting its stored output for BODY
   and TAIL flits.
4. A locked VC is allowed to use its own reserved output.
5. Other VCs cannot acquire an output already reserved by another VC.
6. A TAIL releases its reservation only after a successful grant
   on the reserved output.
7. Backpressure does not release or modify an existing reservation.
8. Reset clears all reservations.

## 5. Interface

Inputs:
- `clk`, `rst_n`: clock and active-low reset
- `vc_out`: requested output for each VC
- `vc_data`: head flit of each VC
- `vc_grant`: successful allocator grants
- `grant_out`: granted output for each VC

Outputs:
- `route_locked`: reservation-valid state for each VC
- `locked_out`: reserved output for each VC
- `request_allowed`: indicates whether a request may enter arbitration

## 6. Verification

The standalone testbench `tb/tb_route_reservation.sv` checks:

- Reset behavior.
- HEADER reservation acquisition.
- Owner access to its reserved output.
- Blocking of competing VCs.
- BODY retention.
- TAIL release only after transfer.
- SINGLE flits not creating reservations.
- Independent reservations.
- Reset clearing multiple reservations.

The integrated multi-flit testbench
`tb/tb_noc_router_multiflit.sv` verifies packet forwarding,
backpressure, contention, and release through the complete router.
