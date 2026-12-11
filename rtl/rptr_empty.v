module rptr_empty #(
    parameter ADDR_WIDTH=4
) (
    input rclk,rrst_n,rinc,
    input [ADDR_WIDTH:0] rq2_wptr,
    output reg rempty,
    output [ADDR_WIDTH-1:0] raddr,
    output reg [ADDR_WIDTH:0] rptr
);
    reg [ADDR_WIDTH:0] rbin;
    wire [ADDR_WIDTH:0] rbinnext,rgraynext;
    wire rempty_val;

    assign raddr = rbin[ADDR_WIDTH-1:0];
    assign rbinnext = rbin + (rinc & ~rempty);
    assign rgraynext = (rbinnext>>1)^rbinnext;
    assign rempty_val = (rgraynext==rq2_wptr);

    always @(posedge rclk or negedge rrst_n) begin
        if(!rrst_n) begin
            rbin<=0;
            rptr<=0;
            rempty<=1'b1;
        end
        else  begin
            rbin<=rbinnext;
            rptr<=rgraynext;
            rempty<=rempty_val;
        end 
    end
    
endmodule