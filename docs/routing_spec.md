# XY Routing Unit Specification

## Router Configuration
- Number of physical ports: 5
- Coordinate width: 2 bits
- X coordinate range: 0 to 3
- Y coordinate range: 0 to 3
- Routing algorithm: Deterministic XY routing

## Port Mapping
- 0: North
- 1: South
- 2: East
- 3: West
- 4: Local

## Routing Priority
1. If destination X > current X: East
2. If destination X < current X: West
3. If X coordinates match and destination Y < current Y: North
4. If X coordinates match and destination Y > current Y: South
5. If both coordinates match: Local

## Routing Properties
- X dimension is traversed before Y dimension.
- One output port is selected per routing decision.
- Routing is deterministic.
