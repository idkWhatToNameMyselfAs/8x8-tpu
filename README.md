# 8×8 TPU

A small INT8 matrix-multiply accelerator modelled on Google's first TPU: an 8×8 weight-stationary systolic array, the SRAM that feeds it, and the control that keeps it busy. 

It computes `C = A × W` and converts each 32-bit result back to INT8, so one layer's output can be fed straight in as the next layer's input.

## How it works

```text
            AXI4-Lite (host)                       AXI4 64-bit (external memory)
                  │                                          │
             tpu_regs ── cmd_fetch ──► load / execute / store queues
                                              │
                                          tile_dma
                         ┌────────────────────┼───────────────────┐
                         ▼                    ▼                   ▲
                  unified_buffer         weight_fifo              │
                  256 KB, 8 banks        4 tiles                  │
                         │ inputs             │ weights           │
                         ▼                    ▼                   │
                  ┌──────────────────────────────────┐            │
                  │   systolic_array  8×8 INT8 PEs   │            │
                  └──────────────────────────────────┘            │
                         │ partial sums                           │
                         ▼                                        │
                  accum_sram (32-bit) ──► vector_unit ──► unified_buffer
                                          bias · scale · round · ReLU · saturate
```

1. **Commands.** The host writes a list of 128-bit commands to memory and starts the TPU through its registers. `cmd_fetch` sorts the commands into three queues (load, execute and store) so that all three can run at the same time.
2. **Load.** `LOAD_A` copies input tiles into the unified buffer, or layer parameters into `param_mem`. `LOAD_W` streams weight tiles into the weight FIFO.
3. **Compute.** `MATMUL` streams input rows into the array. Weights stay fixed in the PEs while partial sums flow down each column and are accumulated in `accum_sram`. Each PE holds two weight sets, so the next tile's weights load while the current tile runs, and tiles follow each other with no gap.
4. **Drain.** `DRAIN` passes a finished block through the vector unit, `y = sat8(((acc + bias) · mult + 2^(shift−1)) >> shift)`, and writes the INT8 results back to the buffer. It runs during the next block's first tile.
5. **Store.** `STORE` copies the results out to memory. `FENCE` waits for all earlier commands to finish, then raises the interrupt.

## Key specs

| | |
| --- | --- |
| Array | 8×8 processing elements (PEs), parameter `N` (also runs at 16×16 with no other RTL change), weight-stationary |
| Data types | signed INT8 operands, 32-bit accumulators |
| Clock | > 100 MHz (stretch goal 200 MHz on FPGA) |
| Peak | 6.4 GMAC/s (12.8 GOPS) at 100 MHz |
| On-chip memory | 256 KB unified buffer · 8 × 1 KB accumulator RAMs · 256 B weight FIFO · 4 KB parameter RAM |
| Interfaces | AXI4-Lite control registers + interrupt, AXI4 64-bit master with bursts of up to 16 beats |
| Instructions | `LOAD_A`, `LOAD_W`, `MATMUL`, `DRAIN`, `STORE`, `FENCE` |

## Goals

- **Utilisation:** at least 90% of peak (5.76 GMAC/s) on a 512 × 512 × 512 matmul, including data movement.
- **Correctness:** bit-exact against NumPy for matmuls and for a quantised 784-128-10 MLP.
- **Predictability:** the hardware's performance counters stay within 10% of a Python cycle model.
- **FPGA:** above 100 MHz on an Artix-7 100T, using about 80 DSPs and 69 RAMB36.
- **Chip:** 100 MHz at the slow corner, using real SRAM macros (IHP 130 nm open PDK).
- **Learning:** compare weight-stationary with output-stationary dataflow, and practise pipelining, data reuse, clock gating and formal verification on a complete design.

## Roadmap

- [ ] **A: Array.** Python models, PE, 4×4 → 8×8 array, double-buffered weights, dataflow comparison
- [ ] **B: SRAM datapath.** Accumulators, vector unit, weight FIFO, unified buffer
- [ ] **C: Control and system.** Command queues, DMA, registers, full matmul and MLP runs
- [ ] **D: Scale and implement.** N = 16, FPGA place and route, chip build

## Tools

Python + NumPy (reference models) · Verilator + cocotb (regression) · cocotbext-axi · JasperGold (formal) · VCS/Verdi · Vivado · Genus/Innovus/Tempus
