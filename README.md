# Synchronous FIFO Design & Verification

A parameterized, single-clock FIFO implemented in Verilog HDL, with a self-checking testbench and waveform dump.

## Features

- Configurable data width and FIFO depth.
- Synchronous, active-high reset.
- Independent read and write enables on a common clock.
- Read and write pointers with explicit circular wraparound.
- `full`, `empty`, and occupancy `count` status outputs.
- Overflow and underflow protection: writes while full and reads while empty are ignored.
- Simultaneous read/write support.
- Self-checking testbench covering reset, ordering, full/empty boundaries, blocked invalid operations, and pointer wraparound.

## Project structure

```text
synchronous_fifo_verilog/
├── rtl/
│   └── synchronous_fifo.v
├── tb/
│   └── tb_synchronous_fifo.v
├── sim/
│   └── waveform.png
├── .gitignore
└── README.md
```

## Interface

| Signal | Direction | Description |
|---|---|---|
| `clk` | Input | Common clock |
| `rst` | Input | Synchronous, active-high reset |
| `wr_en` | Input | Write request |
| `rd_en` | Input | Read request |
| `din` | Input | Input data |
| `dout` | Output | Registered read data |
| `full` | Output | FIFO cannot accept another write |
| `empty` | Output | FIFO contains no valid data |
| `count` | Output | Number of stored words |

### Operation details

- A write is accepted when `wr_en && !full`.
- A read is accepted when `rd_en && !empty`.
- `count` increments for write-only, decrements for read-only, and remains unchanged when both or neither operation is accepted.
- If read and write are requested together while the FIFO is empty, the write is accepted and the read is rejected. If requested together while full, the read is accepted and the write is rejected. This follows the independent acceptance rules above.
- `dout` updates on the clock edge of an accepted read and otherwise retains its previous value.

## Run with Icarus Verilog

From the project root:

```bash
iverilog -g2012 -o sim/fifo_tb rtl/synchronous_fifo.v tb/tb_synchronous_fifo.v
vvp sim/fifo_tb
```

The testbench writes `sim/fifo_waveform.vcd`. Open it with GTKWave:

```bash
gtkwave sim/fifo_waveform.vcd
```

Expected final message:

```text
ALL TESTS PASSED
```

## Run on EDA Playground

1. Select **Verilog** as the language and **Icarus Verilog** as the simulator.
2. Paste `rtl/synchronous_fifo.v` into the design pane.
3. Paste `tb/tb_synchronous_fifo.v` into the testbench pane.
4. Enable waveform dumping if required by the playground settings, then run.
5. Inspect `clk`, `rst`, `wr_en`, `rd_en`, `din`, `dout`, `full`, `empty`, and `count`.

## Simulation Results

The FIFO was verified using a Verilog testbench.

The waveform demonstrates:
- FIFO write and read operations
- Full and Empty flag generation
- Occupancy counter updates
- Data ordering
- Pointer wraparound

![FIFO Waveform](sim/waveform.png)

## Parameters

The default testbench configuration is `DATA_WIDTH = 8` and `DEPTH = 8`. The RTL is parameterized. `DEPTH` must be at least 2. The default address width is `$clog2(DEPTH)`; override `ADDR_WIDTH` only if your toolchain requires it, and ensure it is large enough to address all entries.

## Design note

This is a synchronous FIFO, not an asynchronous clock-domain-crossing FIFO. Read and write logic use the same clock. The memory is described as a Verilog register array; synthesis tools may infer RAM or registers depending on the target device and coding constraints.
