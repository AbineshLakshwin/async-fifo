module async_fifo_top #(
    parameter DATA_WIDTH =32,
    ADDR_WIDTH =4 
) (
    input wclk,wrst_n,winc,
    input [DATA_WIDTH-1:0] wdata,
    output wfull,
    input rclk,rrst_n,rinc,
    output [DATA_WIDTH-1:0] rdata ,
    output rempty
);
    wire [ADDR_WIDTH-1:0] waddr,raddr;
    wire [ADDR_WIDTH:0] wptr,rptr,wq2_rptr,rq2_wptr;

    // 1. Synchronize read pointer into write clock domain
    sync_2ff #(
        .ADDR_WIDTH(ADDR_WIDTH)
    ) u_sync_r2w (
        .clk   (wclk),
        .rst_n (wrst_n),
        .d_in  (rptr),
        .q_out (wq2_rptr)
    );

    // 2. Synchronize write pointer into read clock domain
    sync_2ff #(
        .ADDR_WIDTH(ADDR_WIDTH)
    ) u_sync_w2r (
        .clk   (rclk),
        .rst_n (rrst_n),
        .d_in  (wptr),
        .q_out (rq2_wptr)
    );

    // 3. Read pointer & empty flag logic
    rptr_empty #(
        .ADDR_WIDTH(ADDR_WIDTH)
    ) u_rptr_empty (
        .rclk     (rclk),
        .rrst_n   (rrst_n),
        .rinc     (rinc),
        .rq2_wptr (rq2_wptr),
        .rempty   (rempty),
        .raddr    (raddr),
        .rptr     (rptr)
    );

    // 4. Write pointer & full flag logic
    wptr_full #(
        .ADDR_WIDTH(ADDR_WIDTH)
    ) u_wptr_full (
        .wclk     (wclk),
        .wrst_n   (wrst_n),
        .winc     (winc),
        .wq2_rptr (wq2_rptr),
        .wfull    (wfull),
        .waddr    (waddr),
        .wptr     (wptr)
    );

    // 5. Dual-port FIFO memory (blocks writes when full)
    fifo_mem #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) u_fifo_mem (
        .wclk   (wclk),
        .wclken (winc & ~wfull),
        .waddr  (waddr),
        .wdata  (wdata),
        .raddr  (raddr),
        .rdata  (rdata)
    );

    
endmodule