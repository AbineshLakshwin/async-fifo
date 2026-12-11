module wptr_full #(
    parameter ADDR_WIDTH=4
) (
    input wclk,winc,wrst_n,
    input [ADDR_WIDTH:0] wq2_rptr,
    output reg wfull,
    output wire [ADDR_WIDTH-1:0] waddr,
    output reg [ADDR_WIDTH:0] wptr
);
    reg [ADDR_WIDTH:0] wbin;
    wire [ADDR_WIDTH:0] wbinnext,wgraynext;
    wire wfull_val;

    assign waddr = wbin[ADDR_WIDTH-1:0];
    assign wbinnext = wbin + (winc & ~wfull);
    assign wgraynext = wbinnext^(wbinnext>>1);
    assign wfull_val = ( {~{wgraynext[ADDR_WIDTH:ADDR_WIDTH-1]},{wgraynext[ADDR_WIDTH-2:0]}} == wq2_rptr);

    always @(posedge wclk or negedge wrst_n ) begin
        if(!wrst_n) begin
            wbin<=0;
            wfull<=1'b0;
            wptr<=0;
        end
        else begin
            wbin<=wbinnext;
            wfull<=wfull_val;
            wptr<=wgraynext;
        end 
    end

endmodule