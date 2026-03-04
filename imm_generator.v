module msrv32_imm_generator(instr_in, imm_type_in, imm_out);
input [31:7] instr_in;
input [2:0] imm_type_in;
output reg [31:0] imm_out;

parameter i_type = 3'b000, s_type = 3'b010, b_type = 3'b011,
u_type = 3'b100, j_type = 3'b101, csr_type = 3'b110; 

always @(*) begin
case (imm_type_in)
i_type: imm_out = {{20{instr_in[31]}},instr_in[31:20]};
s_type: imm_out = {{20{instr_in[31]}},instr_in[31:25],instr_in[11:7]};
b_type: imm_out = {{20{instr_in[31]}},instr_in[7],instr_in[30:25],instr_in[11:8],1'b0};
u_type: imm_out = {instr_in[31:12],12'h000};
j_type: imm_out = {{12{instr_in[31]}},instr_in[19:12],instr_in[20],instr_in[30:21],1'b0};
csr_type: imm_out = {27'b0,instr_in[19:15]};
default: imm_out = {{20{instr_in[31]}},instr_in[31:20]};
endcase
end

endmodule
