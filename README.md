# Parameterized 5-Port Wormhole NoC Router

## Project Overview

A SystemVerilog implementation of a five-port
Network-on-Chip router featuring deterministic
XY routing, virtual channels, round-robin arbitration,
input buffering and wormhole switching.

## Initial Configuration

- 5 physical ports: North, South, East, West, Local
- 32-bit flit width
- 2 virtual channels per input
- FIFO depth: 4 flits per VC
- Deterministic XY routing
- Round-robin arbitration
- Ready-valid flow control

## Project Status

Day 1: Project setup and FIFO implementation.
