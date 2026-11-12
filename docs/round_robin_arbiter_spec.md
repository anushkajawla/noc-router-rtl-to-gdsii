# Round-Robin Arbiter Specification

## Configuration
- Number of requesters: 5
- Request vector width: 5 bits
- Grant vector width: 5 bits
- Arbitration: Round-robin
- Reset: Synchronous, active-low

## Operation
- The arbiter examines the request vector.
- It starts searching from the current round-robin pointer.
- It selects the first active requester.
- Exactly one grant is generated when a request exists.
- The pointer advances after an accepted grant.
- If no request exists, no grant is generated.
- If the grant is not accepted, the pointer does not advance.

## Fairness
- Continuously requesting inputs receive grants in rotating order.
- A requester should not be permanently bypassed by other active requesters.

## Important Signals
- req: Request vector
- grant: One-hot grant vector
- grant_valid: Indicates a valid grant
- grant_idx: Winning requester index
- grant_ready: Grant acceptance signal
- rr_ptr: Next search starting position
