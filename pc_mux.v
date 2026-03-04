module msrv32_pc(rst_in, pc_in, pc_src_in, ahb_ready_in, epc_in, trap_address_in, branch_taken_in, iaddr_in,iaddr_out, pc_plus_4_out, misaligned_instr_out, pc_mux_out);
input rst_in, branch_taken_in, ahb_ready_in;
input [1:0] pc_src_in;
input [31:0] epc_in, trap_address_in, iaddr_in, pc_in;
output misaligned_instr_out;
output reg [31:0] iaddr_out, pc_mux_out;
output [31:0] pc_plus_4_out;

wire [31:0] next_pc;

assign pc_plus_4_out = pc_in + 32'h00000004;
assign next_pc = (branch_taken_in) ? {iaddr_in[31:1],1'b0} : pc_plus_4_out;
assign misaligned_instr_out = branch_taken_in & next_pc[1];


always @(*) begin
case (pc_src_in)
2'b00: pc_mux_out = 32'h0;
2'b01: pc_mux_out = epc_in;
2'b10: pc_mux_out = trap_address_in;
2'b11: pc_mux_out = next_pc;
endcase
end

always @(*) begin
if(rst_in) iaddr_out = 32'h0;
else begin
if (ahb_ready_in) iaddr_out = pc_mux_out;
else iaddr_out = iaddr_out;
end
end
endmodule
