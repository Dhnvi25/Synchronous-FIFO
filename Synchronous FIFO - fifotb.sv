`timescale 1ns/1ps

module sync_fifo_tb;

    logic clk;
    logic rst;
    logic wr_en;
    logic rd_en;
    logic [7:0] din;

    logic [7:0] dout;
    logic full;
    logic empty;

    // Instantiate the FIFO.
    sync_fifo #(
        .DATA_WIDTH(8),
        .DEPTH(4)
    ) DUT (
        .clk(clk),
        .rst(rst),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .din(din),
        .dout(dout),
        .full(full),
        .empty(empty)
    );

    // Clock period: 10 ns.
    always #5 clk = ~clk;

    initial begin
        clk   = 0;
        rst   = 1;
        wr_en = 0;
        rd_en = 0;
        din   = 0;

        #20;
        rst = 0;

        // ==========================================
        // CASE 1: Four writes, then four reads
        // ==========================================
        $display("\nCASE 1: Four writes, then four reads");

        wr_en = 1;
        din = 10;
        #10;
        $display("Write 10: count=%0d", DUT.count);

        din = 20;
        #10;
        $display("Write 20: count=%0d", DUT.count);

        din = 30;
        #10;
        $display("Write 30: count=%0d", DUT.count);

        din = 40;
        #10;
        $display("Write 40: count=%0d full=%b",
                 DUT.count, full);

        wr_en = 0;
        rd_en = 1;

        #10;
        $display("Read: dout=%0d count=%0d", dout, DUT.count);

        #10;
        $display("Read: dout=%0d count=%0d", dout, DUT.count);

        #10;
        $display("Read: dout=%0d count=%0d", dout, DUT.count);

        #10;
        $display("Read: dout=%0d count=%0d empty=%b",
                 dout, DUT.count, empty);

        rd_en = 0;

        // ==========================================
        // CASE 2: Four writes + one extra write
        // ==========================================
        $display("\nCASE 2: Fill FIFO and attempt an extra write");

        wr_en = 1;

        din = 50;
        #10;

        din = 60;
        #10;

        din = 70;
        #10;

        din = 80;
        #10;

        $display("Four items stored: count=%0d full=%b",
                 DUT.count, full);

        // FIFO is full. Attempt to write 90.
        din = 90;

        if (full)
            $display("Write 90 requested: No more free slots");

        #10;
        wr_en = 0;

        $display("After extra write attempt: count=%0d full=%b",
                 DUT.count, full);

        // ==========================================
        // CASE 3: Four reads + one extra read
        // Continue with the data from Case 2.
        // ==========================================
        $display("\nCASE 3: Drain FIFO and attempt an extra read");

        rd_en = 1;

        #10;
        $display("Read: dout=%0d count=%0d", dout, DUT.count);

        #10;
        $display("Read: dout=%0d count=%0d", dout, DUT.count);

        #10;
        $display("Read: dout=%0d count=%0d", dout, DUT.count);

        #10;
        $display("Read: dout=%0d count=%0d empty=%b",
                 dout, DUT.count, empty);

        // Keep rd_en high for a fifth read attempt.
        if (empty)
            $display("Extra read requested: No more elements");

        #10;
        rd_en = 0;

        $display("After extra read attempt: count=%0d empty=%b dout=%0d",
                 DUT.count, empty, dout);

        // ==========================================
        // CASE 4: Simultaneous read and write
        // ==========================================
        $display("\nCASE 4: Simultaneous read and write");

        // 4A: EMPTY — only the write succeeds.
        // Store 100; no valid read occurs.
        wr_en = 1;
        rd_en = 1;
        din   = 100;

        #10;
        $display("EMPTY + both: count=%0d dout=%0d (held)",
                 DUT.count, dout);

        // 4B: PARTIALLY FILLED — both succeed.
        // Read 100 and write 110. Count remains 1.
        din = 110;

        #10;
        $display("PARTIAL + both: read=%0d count=%0d",
                 dout, DUT.count);

        // Prepare the full condition.
        // Existing item: 110. Add 120, 130, 140.
        rd_en = 0;

        din = 120;
        #10;

        din = 130;
        #10;

        din = 140;
        #10;

        $display("Prepared full FIFO: count=%0d full=%b",
                 DUT.count, full);

        // 4C: FULL — only the read succeeds.
        // Read 110; write of 150 is blocked.
        rd_en = 1;
        din   = 150;

        #10;
        wr_en = 0;
        rd_en = 0;

        $display("FULL + both: read=%0d count=%0d full=%b\n\n",
                 dout, DUT.count, full);

        #10;
        $finish;
    end

endmodule
