module msrv32_reg_block_1(pc_mux_in, clk, rst, pc_out);
input [31:0] pc_mux_in;
input clk, rst;
output reg [31:0] pc_out;

always @ (posedge clk or posedge rst)
begin
if(rst) pc_out <= 32'h00000000;
else pc_out <= pc_mux_in;
end
endmodule
/*
module regb1_tb;
	reg clk, rst;
	reg [31:0] pc_in;
	wire [31:0] pc_out;

	msrv32_reg_block_1 dut(.pc_mux_in(pc_in), .clk(clk), .rst(rst), .pc_out(pc_out));
	always #5 clk = ~clk;

	task rst_dut();
  	begin
    rst=1'b1;
    #10;
    rst=1'b0;
  	end
  	endtask

 	task din(input [31:0] i);
  	begin
    @(negedge clk);
    	pc_in = i;
  	end
  	endtask

	initial $monitor("time = %0t, clk = %0d, rst = %0d, in = %0d, out = %0d", $time, clk, rst, pc_in, pc_out);

	initial begin
		pc_in <= 32'b0;
		clk <= 0;
		rst <= 0;
		
		#5 din(32'b00110110);
		rst_dut();
		#5 din(32'b00110100);
		#5 din(32'b00110100);
		#5 din(32'b00100100);
		#5 din(32'b10111000);
		rst_dut();
		#5 din(32'b00110110);
		$finish();
	end
endmodule
*/
