# Parameterized Dual-Clock Asynchronous FIFO

Parameterized 16x32 asynchronous FIFO in Verilog based on Cliff Cummings' Style #2 Gray-code pointer architecture, verified using a constrained-random SystemVerilog OOP testbench in Siemens QuestaSim and synthesized in Xilinx Vivado.

## Architecture

The design separates the write (`wclk`) and read (`rclk`) clock domains using dual binary/Gray counters and two-stage flip-flop synchronizers for safe Clock Domain Crossing (CDC):

- `rtl/fifo_mem.v` — Parameterized dual-port memory (`DATA_WIDTH=32`, `ADDR_WIDTH=4`) with synchronous write and combinational read.
- `rtl/wptr_full.v` — Write-domain binary/Gray pointer logic and registered look-ahead `wfull` generation.
- `rtl/rptr_empty.v` — Read-domain binary/Gray pointer logic and registered look-ahead `rempty` generation.
- `rtl/sync_2ff.v` — Two-stage flip-flop synchronizer instantiated for both `rptr -> wclk` and `wptr -> rclk` crossings.
- `rtl/async_fifo_top.v` — Top-level FIFO integration.

![RTL Schematic](docs/rtl_schematic.png)

## Verification

### 1. Directed Simulation (Icarus Verilog + GTKWave)

- `tb/tb_async_fifo.v` verifies reset behavior, 1-bit Gray-code pointer transitions, 2-cycle synchronizer latency, and full/empty wrap-around conditions across mismatched clocks.

```bash
iverilog -o sim.out rtl/fifo_mem.v rtl/sync_2ff.v rtl/rptr_empty.v rtl/wptr_full.v rtl/async_fifo_top.v tb/tb_async_fifo.v
vvp sim.out
```

### 2. Constrained-Random SystemVerilog OOP Testbench (Siemens QuestaSim)

- `tb/tb_sv_oop.sv` implements a modular verification environment (`fifo_if`, `fifo_tx`, `fifo_gen`, `fifo_drv`, `fifo_mon`, `fifo_scb`, `fifo_env`) with weighted read/write constraints, race-free negedge driving, dual-clock monitoring, and a reference-queue scoreboard using 4-state `!==` checks.

| Stress Scenario        | `wclk` / `rclk`    | Randomized Ops | Valid Writes | Reads Verified | Mismatches | `wfull` Blocks | `rempty` Blocks |
| :--------------------- | :----------------- | :------------: | :----------: | :------------: | :--------: | :------------: | :-------------: |
| Fast Write / Slow Read | 100 MHz / 38.5 MHz |     10,000     |    4,990     |     4,975      |     0      |     1,999      |        1        |
| Slow Write / Fast Read | 38.5 MHz / 100 MHz |     10,000     |    5,019     |     5,017      |     0      |       0        |      1,932      |
| **Total**              | **Dual-Ratio CDC** |   **20,000**   |  **10,009**  |   **9,992**    |   **0**    |   **1,999**    |    **1,933**    |

## Synthesis (Xilinx Vivado 2025.2)

Target device: Artix-7 (`xc7a200tfbg676-2`), default parameters (`DATA_WIDTH=32`, `ADDR_WIDTH=4`).

| Resource                             | Used | Available | Utilization |
| :----------------------------------- | :--: | :-------: | :---------: |
| Slice LUTs (Logic + Distributed RAM) |  45  |  134,600  |    0.03%    |
| Slice Registers (FF)                 |  40  |  269,200  |    0.01%    |
| Latches                              |  0   |     —     |    0.00%    |
| Bonded IOs                           |  72  |    400    |   18.00%    |
