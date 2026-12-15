# Parameterized Synchronous FIFO (SystemVerilog)

## Overview

This project implements a **synchronous First-In, First-Out (FIFO) buffer** in SystemVerilog and demonstrates its operation through simulation in AMD Vivado. It uses a common clock for reads and writes, circular pointers for memory access, and an occupancy counter to generate full and empty flags.

The project was developed as a **frontend VLSI / RTL design exercise**, covering parameterized hardware design, sequential logic, boundary conditions, and waveform-based debugging.

---

## Features

- Parameterized data width and storage depth
- Default configuration: **8-bit data, 4 storage locations**
- Single-clock, rising-edge read and write operations
- Active-high synchronous reset
- Circular read/write pointers with wraparound
- Occupancy tracking with full and empty flags
- Protection against writing while full and reading while empty
- Simultaneous read/write operation with defined boundary behavior
- Registered output that holds the latest accepted read value
- Directed SystemVerilog testbench with four functional cases

---

## Project Structure

| File | Description |
|---|---|
| `sync_fifo.sv` | FIFO storage and control RTL |
| `sync_fifo_tb.sv` | Directed simulation testbench |
| `README.md` | Project documentation |

---

## Architecture

### 1. Storage Array

The FIFO stores `DEPTH` items, each `DATA_WIDTH` bits wide:

```systemverilog
logic [DATA_WIDTH-1:0] mem [0:DEPTH-1];
```

The default configuration provides four 8-bit locations. Items remain in their physical locations until overwritten by later accepted writes; reads do not shift or erase memory contents.

### 2. Read and Write Pointers

- `wr_ptr` selects the location for the next accepted write.
- `rd_ptr` selects the oldest unread item when the FIFO is not empty.
- Both pointers wrap to zero after reaching `DEPTH - 1`.

The pointer width is derived from the configured depth:

```systemverilog
localparam int PTR_WIDTH = (DEPTH > 1) ? $clog2(DEPTH) : 1;
```

For depth 4, each pointer is 2 bits wide and addresses locations 0 through 3.

### 3. Occupancy Counter and Status Flags

The counter tracks unread items, including both the empty and full states:

```systemverilog
localparam int COUNT_WIDTH = $clog2(DEPTH + 1);

assign full  = (count == DEPTH);
assign empty = (count == 0);
```

For depth 4, occupancy ranges from 0 to 4, requiring a 3-bit counter. The extra count value represents zero occupancy; it does not add a storage location.

| Accepted operation | Counter update |
|---|---|
| Write only | Increment |
| Read only | Decrement |
| Both | Hold |
| Neither | Hold |

### 4. Read and Write Control

```systemverilog
assign write_accept = wr_en && !full;
assign read_accept  = rd_en && !empty;
```

On an accepted write, input data enters memory:

```systemverilog
mem[wr_ptr] <= din;
```

On an accepted read, stored data moves to the output register:

```systemverilog
dout <= mem[rd_ptr];
```

Requests held high are evaluated at every rising edge. Blocked requests leave the corresponding pointer unchanged. Full and empty flags indicate the boundary conditions; there are no separate error outputs.

### 5. Simultaneous Read and Write

Both requests are evaluated using the state **before the clock edge**:

| FIFO state | Accepted operations | Count afterward |
|---|---|---|
| Empty | Write only | 1 |
| Partially filled | Read and write | Unchanged |
| Full | Read only | `DEPTH - 1` |

This implementation does not bypass incoming data directly to the output while empty. A write blocked while full must be retried, even if a read frees a location on that edge.

### 6. Reset

At a rising edge with `rst = 1`, the pointers, counter, and output become zero. Reset takes priority over reads and writes. The memory array is not reset because zero occupancy marks previous contents as invalid.

---

## Interface

| Signal | Direction | Description |
|---|---|---|
| `clk` | Input | Common read/write clock |
| `rst` | Input | Active-high synchronous reset |
| `wr_en` | Input | Write request |
| `rd_en` | Input | Read request |
| `din[DATA_WIDTH-1:0]` | Input | Data to store |
| `dout[DATA_WIDTH-1:0]` | Output | Latest accepted read result |
| `full` | Output | All storage locations occupied |
| `empty` | Output | No unread items available |

`DATA_WIDTH` and `DEPTH` must both be at least 1. The directed testbench uses the default 8-bit, depth-4 configuration.

---

## Debugging Journey

### Read Output Remained at Zero

During simulation, input data and status flags changed, but `dout` stayed at zero after reset.

**Cause:** The read assignment had its source and destination reversed:

```systemverilog
// Incorrect: writes the output value back into memory.
mem[rd_ptr] <= dout;
```

This overwrote the addressed location with the held output value instead of returning the stored item.

**Fix:** Copy memory data into the output register:

```systemverilog
// Correct: returns the oldest unread item.
dout <= mem[rd_ptr];
```

### Consistent Sequential Assignments

Blocking assignments used for pointer updates and output reset were replaced with **nonblocking assignments (`<=`)** inside `always_ff`.

This keeps register updates consistent: memory accesses use the current pointer values, while pointer changes take effect through the scheduled sequential updates.

---

## Final Verification

The design was simulated in Vivado using a **10 ns clock period** and a simple delay-based testbench. Inputs change away from rising clock edges, and behavior is inspected in the waveform viewer.

### Case 1: Four Writes, Four Reads

| Written sequence | Expected read sequence | Occupancy |
|---|---|---|
| 10, 20, 30, 40 | 10, 20, 30, 40 | Increases from 0 to 4, then returns to 0 |

This demonstrates FIFO ordering and the full-to-empty transition.

### Case 2: Extra Write While Full

Store `50, 60, 70, 80`, then attempt to write `90`.

- `full` is asserted after the fourth write.
- The write of `90` is blocked.
- Occupancy remains 4 and unread data is preserved.

### Case 3: Extra Read While Empty

Continue from Case 2 and request five reads.

- Four successful reads return `50, 60, 70, 80`.
- The fifth read is blocked with `empty = 1`.
- Count stays at zero and `dout` holds 80.

A held `dout` value is not a new valid read result.

### Case 4: Simultaneous Read and Write

| Starting condition | Input | Expected behavior |
|---|---|---|
| Empty | 100 | Store 100; block read; count becomes 1 |
| Partially filled with 100 | 110 | Read 100 and store 110; count stays 1 |
| Full with 110, 120, 130, 140 | 150 | Read 110; block write of 150; count becomes 3 |

Pointer wraparound also occurs during the test sequence. Verification is based on waveform inspection of these directed cases, rather than automated assertions or exhaustive coverage.

---

## Tools Used

- **SystemVerilog** — RTL and testbench development
- **AMD Vivado** — project setup and behavioral simulation
- **XSim** — simulation execution
- **Vivado Waveform Viewer** — inspection of data, status flags, pointers, and occupancy

---

## Running the Simulation

1. Add `sync_fifo.sv` as a design source.
2. Add `sync_fifo_tb.sv` as a simulation source.
3. Set `sync_fifo_tb` as the simulation top.
4. Run behavioral simulation until `$finish`.
5. Inspect the interface signals and add `count`, `wr_ptr`, and `rd_ptr` from the `DUT` instance.

For easier inspection, display data and occupancy as unsigned decimal values. In the supplied testbench, Case 1 returns 10, 20, 30, and 40 after the rising edges at 65, 75, 85, and 95 ns.

---

## What I Learned

- Translating FIFO behavior into storage and control logic
- Distinguishing storage addresses from occupancy values
- Calculating register widths using `$clog2`
- Implementing circular pointers and wraparound
- Using nonblocking assignments in clocked logic
- Distinguishing requests from accepted operations
- Defining simultaneous read/write behavior at full and empty boundaries
- Debugging incorrect data flow through waveform analysis
- Building clear, case-based testbench stimulus

---

## Future Improvements

- Automated data comparisons and SystemVerilog assertions
- Tests across multiple widths and depths
- Almost-full and almost-empty status flags
- Explicit read-valid or error indication
- Support for accepting a write during a simultaneous read while full
- Synthesis, timing analysis, and FPGA hardware validation

These are potential extensions; the current project demonstrates RTL functionality through simulation.

---

## Author

**Dhanvi Prasada**
