module bin_counter #(
    parameter ADDR_WIDTH =4
) (
    input clk,
    input rst_n,
    input inc,
    output reg [ADDR_WIDTH:0] ptr,
    output wire [ADDR_WIDTH-1:0] addr
);

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) 
            ptr <= 0;
        else if (inc) 
            ptr <= ptr + 1'b1;
    end
    
    assign addr = ptr[ADDR_WIDTH-1:0];


endmodule