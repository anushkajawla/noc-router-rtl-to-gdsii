# Crossbar Specification

## 1. Overview

The crossbar is a combinational data-switching fabric.
It transfers data from granted input virtual channels
to their allocated physical output ports.

## 2. Parameters

| Parameter | Default | Description |
|---|---:|---|
| DATA_WIDTH | 32 | Width of each data word |
| NUM_PORTS | 5 | Number of physical ports |
| NUM_VCS | 2 | Virtual channels per input |
| NUM_REQ | NUM_PORTS * NUM_VCS | Total input VC requesters |

## 3. Inputs

| Signal | Description |
|---|---|
| vc_data | Data from every input VC |
| vc_grant | Grant indicator for each input VC |
| grant_out | Allocated output port for each input VC |

## 4. Outputs

| Signal | Description |
|---|---|
| out_data | Data delivered to each physical output |
| out_valid | Indicates whether an output carries valid data |

## 5. Functional Behavior

1. The crossbar is purely combinational.
2. All outputs default to zero and invalid.
3. A granted input VC sends its data to its allocated output.
4. Only valid output-port indices are used.
5. The switch allocator must ensure no output receives
   more than one grant in a cycle.
6. The crossbar does not perform arbitration or buffering.

## 6. Reset and Timing

The crossbar has no clock or reset.
Its outputs respond combinationally to its inputs.

## 7. Verification Goals

- Idle behavior.
- Correct routing from every input VC to every output.
- Simultaneous transfers to different outputs.
- Correct output-valid signals.
- No unintended changes to unselected outputs.
- Invalid output index is ignored.
