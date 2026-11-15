# Day 10 — Packet-Level and Randomized Verification

## Objective

Verify the integrated five-port NoC router using packet-level
scoreboards, randomized traffic, output backpressure, concurrent
input activity, and virtual-channel contention.

## Router Configuration

- Physical ports: 5
- Virtual channels per input: 2
- Flit width: 32 bits
- Input FIFO depth: 4
- Routing algorithm: deterministic XY
- Topology target: 4x4 mesh
- Packet types: HEADER, BODY, TAIL, SINGLE

## Verification Tests

### 1. Packet Scoreboard

- Three directed packets
- Eight flits accepted and received
- Zero mismatches
- PASS

### 2. Parallel Output Scoreboard

- Five simultaneous input packets
- Five distinct output destinations
- Output backpressure
- Five accepted and received
- PASS

### 3. Random Single-Flit Traffic

- 100 packets per simulation
- Random input selection, VC, destination and backpressure
- Five tested seeds
- PASS

### 4. Concurrent Random Traffic

- 100 packets per simulation
- Five independently driven physical inputs
- Random VC and destination selection
- Random output backpressure
- Five tested seeds
- Maximum five simultaneous input transfers observed
- PASS

### 5. Randomized Multi-Flit Packets

- 30 packets per simulation
- Random packet lengths from two to five flits
- HEADER/BODY/TAIL ordering checked
- Random output backpressure
- Five tested seeds
- PASS

### 6. Dual-VC Contention

- Two independent virtual channels on one physical input
- Both packets target East
- VC0 reserves East first
- VC1 waits until VC0 releases the reservation
- Six flits transferred in correct order
- Eleven blocked cycles observed
- PASS

## Scoreboard Strategy

- Directed tests compare transmitted flits against expected data.
- Random single-flit tests use unique packet IDs.
- Concurrent tests detect missing, duplicate, unexpected and
  corrupted transfers.
- Multi-flit tests check ordered HEADER/BODY/TAIL sequences.
- Dual-VC tests verify packet ownership during output contention.

## Reproducibility

Tested random seeds:

- 12345
- 2026
- 31415
- 45678
- 98765

## Verification Limitations

- Randomized multi-flit traffic currently uses one VC.
- Dual-VC packet contention is directed, not fully randomized.
- Concurrent randomized traffic uses SINGLE flits.
- No formal verification has been performed.
- Functional simulation does not establish timing closure,
  physical implementation quality or exhaustive correctness.

## Next Steps

- Additional coverage and assertions
- Synthesis and timing analysis
- Physical-design feasibility and PPA evaluation
