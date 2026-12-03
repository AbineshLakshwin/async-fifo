`timescale 1ns/1ps 

module tb_phase1a;

    reg clk =1'b0;
    reg rst_n =1'b0;
    reg winc =1'b0;
    reg rinc =1'b0;
    reg [31:0]wdata =32'b0;

    wire [31:0] rdata;
    wire [4:0] wptr;
    wire [4:0] rptr;
    wire [3:0] waddr;
    wire [3:0] raddr;

    always begin
        #5;
        clk=~clk;
    end

    bin_counter #(4) u_wcnt(
        .clk(clk),
        .rst_n(rst_n),
        .inc(winc),
        .ptr(wptr),
        .addr(waddr)
    );

    bin_counter #(4) u_rcnt(
        .clk(clk),
        .rst_n(rst_n),
        .inc(rinc),
        .ptr(rptr),
        .addr(raddr)
    );

    fifo_mem #(32,4) u_ram(
            .wclk(clk),
            .wclken(winc),
            .waddr(waddr),
            .wdata(wdata),
            .raddr(raddr),
            .rdata(rdata)
        );

    initial begin
        #12;
        rst_n=1;
        @(negedge clk);
            winc=1;
            wdata=32'hDEAD_BEEF;
        @(negedge clk);
            wdata=32'hCAFE_BABE;
        @(negedge clk);
            wdata=32'h1234_5678;
        @(negedge clk);
            winc=0;
        #10;
        $display("Read 0: %h", rdata);
        @(negedge clk);
            rinc=1;
        @(negedge clk);
            $display("%h", rdata);
        @(negedge clk);
            $display("%h", rdata);
            rinc=0;
        #10;
        $finish;
    end
endmodule