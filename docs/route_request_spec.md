# Route Request Unit Specification

## 1. Purpose

Generate routing requests for all input virtual channels
of a 5-port NoC router.

## 2. Architecture

- Physical input ports: 5
- Virtual channels per input: 2
- Total input virtual channels: 10
- Flit width: 32 bits
- Coordinate width: 2 bits

## 3. Inputs

- Current router X and Y coordinates.
- Valid signal for each of the 10 virtual channels.
- Head flit data for each virtual channel.
- Route-locked status for each virtual channel.
- Previously reserved output port for each locked route.

## 4. Outputs

- One request bit per virtual channel (vc_req).
- One 3-bit output-port selection per virtual channel (vc_out).

## 5. Routing behavior

- Header (00): decode destination and calculate XY route.
- Single (11): decode destination and calculate XY route.
- Body (01): use the previously reserved route.
- Tail (10): use the previously reserved route.
- Body and tail flits without a valid route reservation
  must not generate requests.
- Invalid input virtual channels must not generate requests.

## 6. Output port encoding

| Port | Encoding |
|------|----------|
| North | 000 |
| South | 001 |
| East  | 010 |
| West  | 011 |
| Local | 100 |

## 7. Important assumptions

- The switch allocator accepts 10 request bits.
- The switch allocator receives one destination port per VC.
- The packet route tracker manages route reservation separately.
- A request is not equivalent to a successful transfer.
  A transfer occurs only when the corresponding grant is accepted.
