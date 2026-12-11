`timescale 1ns/1ps 

module tb_async_fifo;
    reg wclk =1'b0;
    reg rclk=1'b0;
    reg wrst_n =1'b0;
    reg rrst_n=1'b0;
    reg winc =1'b0;
    reg rinc =1'b0;
    reg [31:0] wdata =32'b0;

    wire [31:0] rdata;
    wire wfull,rempty;

    integer i;

    always #5 wclk = ~wclk;
    always #13 rclk = ~rclk;

    async_fifo_top #(
        .DATA_WIDTH(32),
        .ADDR_WIDTH(4)
    ) u_dut (
        .wclk   (wclk),
        .wrst_n (wrst_n),
        .winc   (winc),
        .wdata  (wdata),
        .wfull  (wfull),
        .rclk   (rclk),
        .rrst_n (rrst_n),
        .rinc   (rinc),
        .rdata  (rdata),
        .rempty (rempty)
    );

    initial begin
        $dumpfile("fifo.vcd");
        $dumpvars(0, tb_async_fifo);

        wrst_n=0; 
        rrst_n=0;
        #30;
        wrst_n=1;
        rrst_n=1;
        $display("After reset -> rempty=%b (expected 1), wfull=%b (expected 0)", rempty, wfull);

        // 1. Fill to Full (16 writes)
        for (i = 0; i < 16; i = i + 1) begin
            @(negedge wclk);
            winc  = 1;
            wdata = 32'hA000_0000 + i;
        end
        @(negedge wclk);
        winc = 0;
        $display("After 16 writes -> wfull=%b (expected 1)", wfull);

        // 2. Wait for wptr to cross 2-FF synchronizer into rclk domain
        #60;
        $display("After CDC sync  -> rempty=%b (expected 0)", rempty);

        // 3. Drain to Empty (16 reads)
        for (i = 0; i < 16; i = i + 1) begin
            @(negedge rclk);
            $display("Read %2d: %h (expected %h)", i, rdata, 32'hA000_0000 + i);
            rinc = 1;
        end
        @(negedge rclk);
        rinc = 0;

        // 4. Final Empty check & finish
        #40;
        $display("After 16 reads  -> rempty=%b (expected 1)", rempty);
        $finish;
    end

endmodule