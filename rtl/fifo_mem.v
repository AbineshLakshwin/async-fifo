module fifo_mem #(
    parameter
    DATA_WIDTH=32,
    ADDR_WIDTH=4
) (
    input wclk,
    input wclken,
    input [ADDR_WIDTH-1:0] waddr,
    input [DATA_WIDTH-1:0] wdata,
    input [ADDR_WIDTH-1:0] raddr,
    output [DATA_WIDTH-1:0] rdata
);

    localparam DEPTH = (1<<ADDR_WIDTH);
    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    always @(posedge wclk ) begin
        if (wclken)
         mem[waddr] <= wdata;   
    end

    assign rdata = mem[raddr];

endmodule



