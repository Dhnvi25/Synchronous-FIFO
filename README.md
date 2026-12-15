# Synchronous-FIFO
Designed and simulated a parameterized synchronous FIFO in SystemVerilog with circular read/write pointers, occupancy tracking, full/empty flags, and overflow/underflow protection. Verified FIFO ordering and simultaneous read/write behavior using a directed testbench in AMD Xilinx Vivado.

A parameterized First-In, First-Out (FIFO) buffer with a common clock for read and write operations. The design preserves data order using circular pointers, tracks occupancy with a counter, and prevents writes when full and reads when empty.

Developed and simulated using SystemVerilog and AMD Vivado, with a directed testbench demonstrating normal operation, full/empty protection, and simultaneous read/write requests.
Features

    Configurable data width and FIFO depth.
    Rising-edge synchronous reads and writes.
    Active-high synchronous reset.
    Circular read and write pointers with explicit wraparound.
    Occupancy-based full and empty flags.
    Registered read output that holds its value between accepted reads.
    Overflow and underflow prevention by blocking invalid requests.
    Simultaneous read/write support with defined boundary behavior.

Source Files
File	Purpose
sync_fifo.sv	FIFO RTL: storage, pointers, counter, and control logic
sync_fifo_tb.sv	Directed testbench containing four functional cases
README.md	Design description and simulation guide
Parameters
Parameter	Default	Description
DATA_WIDTH	8	Number of bits per stored item
DEPTH	4	Maximum number of unread items

Both parameters must be at least 1. The demonstration testbench uses an 8-bit, depth-4 configuration.

For this configuration, the FIFO has four storage addresses (0–3) and five possible occupancy values (0–4). The pointers therefore need 2 bits, while the counter needs 3 bits.
localparam int PTR_WIDTH = (DEPTH > 1) ? $clog2(DEPTH) : 1;
localparam int COUNT_WIDTH = $clog2(DEPTH + 1);
Interface
Signal	Direction	Width	Description
clk	Input	1	Common clock; operations occur on rising edges
rst	Input	1	Active-high synchronous reset
wr_en	Input	1	Write request
rd_en	Input	1	Read request
din	Input	DATA_WIDTH	Data to write
dout	Output	DATA_WIDTH	Result of the latest accepted read
full	Output	1	Asserted when occupancy equals DEPTH
empty	Output	1	Asserted when occupancy equals zero
How It Works

The storage array holds the data. wr_ptr identifies the next write location, rd_ptr identifies the oldest unread item, and count tracks the number of unread items.
assign full         = (count == DEPTH);
assign empty        = (count == 0);
assign write_accept = wr_en && !full;
assign read_accept  = rd_en && !empty;

On a rising clock edge with reset inactive:

    An accepted write stores din in mem[wr_ptr] and advances the write pointer.
    An accepted read copies mem[rd_ptr] into dout and advances the read pointer.
    Each pointer wraps to zero after address DEPTH - 1.
    The counter changes according to the accepted operations.

Write accepted	Read accepted	Occupancy change
0	0	No change
1	0	Increase by 1
0	1	Decrease by 1
1	1	No change

Reading consumes an item logically; it does not erase the memory bits or shift the remaining data. Consumed locations are reused by subsequent writes.
Simultaneous Requests

Acceptance is determined from the FIFO state before the rising edge.
State before edge	Both wr_en and rd_en high	Occupancy afterward
Empty	Write accepted; read blocked	1
Partially filled	Both accepted	Unchanged
Full	Read accepted; write blocked	DEPTH - 1

There is no direct input-to-output bypass while empty. A write requested while full is blocked even when a read occurs on the same edge; the producer must retry it later.
Reset and Output Behavior

Reset has priority over normal operations. At a rising edge with rst = 1, both pointers, the counter, and dout become zero. The memory array is not cleared because zero occupancy marks all previous contents as invalid.

dout changes only on reset or an accepted read. After the last item is read, it retains that item even though empty = 1. A held output value must not be interpreted as a new successful read.

The design exposes full/empty status rather than separate overflow or underflow error outputs. Requests held high are evaluated at every rising edge.
Directed Testbench

The testbench uses a 10 ns clock period and simple delay-based stimulus. Inputs change at multiples of 10 ns, away from rising edges at 5, 15, 25 ns, and so on. Results are inspected in the waveform; the testbench does not use display statements or automated pass/fail checks.
Case 1 — Four Writes, Four Reads

Write 10, 20, 30, 40, then read four times.

    Occupancy increases from 0 to 4 and decreases back to 0.
    Read results must be 10, 20, 30, 40 in that order.
    full asserts at occupancy 4; empty asserts at occupancy 0.

Case 2 — Write Attempt While Full

Write 50, 60, 70, 80, then attempt to write 90.

    The first four writes succeed.
    The fifth write is blocked because full = 1.
    Occupancy remains 4, and unread data is preserved.

Case 3 — Read Attempt While Empty

Continue from Case 2 and request five reads.

    The first four reads return 50, 60, 70, 80.
    The fifth read is blocked because empty = 1.
    Occupancy stays at zero, and dout holds 80.

Case 4 — Simultaneous Reads and Writes
Scenario	Stimulus	Expected result
Empty	Request both with din = 100	Store 100; block read; count becomes 1
Partially filled	Request both with din = 110	Read 100 and store 110; count stays 1
Full	After adding 120, 130, 140, request both with din = 150	Read 110; block write of 150; count becomes 3

Pointer wraparound also occurs during these cases. This is a focused functional demonstration for the default configuration, not exhaustive verification of all data sequences or parameter values.
Running the Simulation

Use the following project setup in Vivado:

    Add sync_fifo.sv as a design source.
    Add sync_fifo_tb.sv as a simulation source.
    Use sync_fifo_tb as the simulation top.
    Run behavioral simulation until the testbench reaches $finish.
    Inspect clk, rst, wr_en, rd_en, din, dout, full, and empty.
    Add internal signals count, wr_ptr, rd_ptr, write_accept, and read_accept from the DUT instance for a detailed view.

Set the data and counter waveform radix to unsigned decimal to read the example values easily. For the supplied stimulus sequence, the first four read results appear after rising edges at 65, 75, 85, and 95 ns.
Design Scope

This project demonstrates single-clock FIFO RTL and directed functional simulation. It does not implement asynchronous clock-domain crossing, first-word fall-through, or a ready/valid interface. No FPGA resource utilization, timing closure, or hardware deployment results are claimed.
