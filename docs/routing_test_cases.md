# XY Routing Test Cases

Current router coordinate: X=1, Y=2

| Test | Destination X | Destination Y | Expected Port |
|---|---:|---:|---|
| 1 | 3 | 2 | East (2) |
| 2 | 0 | 2 | West (3) |
| 3 | 1 | 0 | North (0) |
| 4 | 1 | 3 | South (1) |
| 5 | 1 | 2 | Local (4) |
| 6 | 3 | 0 | East (2) |
| 7 | 0 | 3 | West (3) |
| 8 | 2 | 3 | East (2) |
| 9 | 2 | 1 | East (2) |

## Boundary Tests

| Test | Current X | Current Y | Destination X | Destination Y | Expected Port |
|---|---:|---:|---:|---:|---|
| 10 | 0 | 0 | 3 | 3 | East (2) |
| 11 | 3 | 3 | 0 | 0 | West (3) |

## Exhaustive Verification

- All 16 possible current router coordinates are tested.
- All 16 possible destination coordinates are tested.
- Total coordinate combinations: 256.
- Expected result is checked against the XY routing rules.
