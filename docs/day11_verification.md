# Day 11 — Protocol Assertions and Functional Coverage

## Objective

Improve NoC router verification using procedural assertions,
reservation-state checking, and functional coverage.

## Verification Components

### Router Protocol Assertions

File: `tb/router_assertions.sv`

Checks:
- Grants require valid VC data.
- At most one VC is granted per physical input.
- At most one requester is granted per output.
- Grants respect output readiness.
- Reserved outputs cannot be stolen.
- Crossbar output data matches the granted VC.

### Reservation Transition Assertions

File: `tb/reservation_assertions.sv`

Checks:
- HEADER transfers establish reservations.
- TAIL transfers release reservations.
- Reservation state matches expected transitions.

### Functional Coverage

File: `tb/router_coverage.sv`

Tracks:
- Successful transfers per VC.
- HEADER, BODY, TAIL, and SINGLE flits.
- Transfers per output port.
- Backpressure cycles.
- Output contention events.
- Parallel transfer cycles.
- Maximum simultaneous transfers.

Coverage uses procedural counters compatible with Icarus Verilog.

## Results

### Dual-VC Contention

- Flits: 6/6
- Router assertion checks: 2548
- Reservation checks: 230
- Assertion errors: 0
- VC0 transfers: 3
- VC1 transfers: 3
- HEADER: 2
- BODY: 2
- TAIL: 2
- Backpressure cycles: 9
- Contention events: 9

### Parallel Scoreboard

- Flits: 5/5
- Router assertion checks: 895
- Reservation checks: 80
- Assertion errors: 0
- SINGLE: 5
- All five output ports exercised
- Maximum simultaneous transfers: 5

## Regression

19 suites passed, 0 failed.

## Limitations

- Coverage counters are not equivalent to complete functional coverage.
- Assertions are simulation-time checks, not formal proofs.
- Coverage was collected from two selected testbenches.
- Additional reset, FIFO boundary, and stress scenarios remain useful.

## Conclusion

Day 11 added reusable verification monitors and demonstrated
correct operation across dual-VC contention and parallel traffic.
