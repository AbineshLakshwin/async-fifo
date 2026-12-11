module sync_2ff #(
    parameter ADDR_WIDTH=4
) (
    input clk,rst_n,
    input [ADDR_WIDTH:0] d_in,
    output reg [ADDR_WIDTH:0] q_out
);
    reg [4:0] q1;

    always @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            q1<=5'b0;
            q_out<=0;
        end
        else begin
            q1<=d_in;
            q_out<=q1;
        end
    end
    
endmodule