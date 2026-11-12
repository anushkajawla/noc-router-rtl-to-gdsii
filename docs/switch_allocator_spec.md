# Switch Allocator Specification

## Configuration
- Physical inputs: 5
- Physical outputs: 5
- Virtual channels per input: 2
- Arbitration: Centralized greedy allocation
- Fairness: Round-robin

## Candidate Selection
- Each physical input selects at most one requesting VC.
- VC selection uses round-robin arbitration.
- A selected VC must have a valid output request.
- Its requested output must be available.

## Output Allocation
- Each output can grant at most one input.
- Each physical input can receive at most one final grant.
- Outputs are considered in round-robin order.
- A grant is accepted only when the corresponding
  input and output are both available.

## Pointer Updates
- Input VC pointer advances after a successful grant.
- Output pointer advances after a successful grant.
- Unaccepted requests do not advance either pointer.

## Crossbar Interface
- vc_grant identifies the winning input VC.
- grant_out identifies its selected output.
## Scheduling Priority
- Output scheduling priority rotates after at least one successful grant.
- If no grant occurs, the scheduling pointer holds its value.
- Input and output arbitration pointers advance only after successful grants.

## Arbitration Limitation
- This is a greedy allocator, not a maximum-matching allocator.
- Each input selects one eligible VC before output allocation.
- An alternative VC is not reconsidered if the selected VC loses output arbitration.
