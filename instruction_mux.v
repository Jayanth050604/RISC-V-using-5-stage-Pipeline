module msrv32_instruction_mux( flush_in, mp_instr_in, opcode_out, funct3_out, funct7_out, rs1addr_out, rs2addr_out, rdaddr_out, csr_addr_out, instr_out);
input flush_in;
input [31:0] mp_instr_in;
output [6:0] opcode_out, funct7_out;
output [2:0] funct3_out;
output [4:0] rs1addr_out, rs2addr_out, rdaddr_out;
output [11:0] csr_addr_out;
output [31:7] instr_out;

wire [31:0] instr = (flush_in) ? 32'h00000013 : mp_instr_in;

assign opcode_out = mp_instr_in[6:0];
assign funct3_out = instr[14:12];
assign funct7_out = instr[31:25];
assign csr_addr_out = instr[31:20];
assign rs1addr_out = instr[19:15];
assign rs2addr_out = instr[24:20];
assign rdaddr_out = instr[11:7];
assign instr_out = instr[31:7];

endmodule
