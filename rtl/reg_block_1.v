module reg_block_1(pc_mux_in, clk, rst, pc_out);
input [31:0] pc_mux_in;
input clk, rst;
output reg [31:0] pc_out;

always @ (posedge clk or posedge rst)
begin
if(rst) pc_out <= 32'h00000000;
else pc_out <= pc_mux_in;
end
endmodule