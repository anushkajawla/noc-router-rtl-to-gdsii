# NoC Flit Format Specification

## 1. Overview

The router uses a 32-bit flit and a 2-bit coordinate
representation for a 4x4 mesh.

## 2. Bit allocation

| Bits | Width | Field |
|------|-------|-------|
| [31:30] | 2 | Destination X |
| [29:28] | 2 | Destination Y |
| [27:26] | 2 | Flit type |
| [25:0] | 26 | Payload |

## 3. Flit types

| Type | Encoding | Meaning |
|------|----------|---------|
| Header | 00 | Starts a multi-flit packet |
| Body | 01 | Packet data |
| Tail | 10 | Ends a multi-flit packet |
| Single | 11 | Complete one-flit packet |

## 4. Routing behavior

- Header flits contain destination coordinates.
- Single-flit packets contain destination coordinates.
- Body and tail flits follow the route established by their header.
- XY routing resolves the horizontal direction before the vertical
  direction.
- The output route of a multi-flit packet must remain reserved
  until its tail flit is transferred.

## 5. Coordinate representation

Coordinates are unsigned 2-bit values from 0 to 3.

The router's current X and Y coordinates are configuration inputs.
The destination coordinates are extracted from the header or
single-flit packet.

## 6. Initial implementation assumptions

- Flit width: 32 bits.
- Coordinate width: 2 bits.
- Physical ports: North, South, East, West, Local.
- Virtual channels per input: 2.
- Total input virtual channels: 10.
- Packet route reservation will be implemented and verified
  separately from combinational route calculation.
