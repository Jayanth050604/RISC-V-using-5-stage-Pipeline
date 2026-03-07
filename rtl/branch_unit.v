module branch_unit(rs1_in, rs2_in, opcode_in, funct3_in, branch_taken_out);
	input [31:0] rs1_in, rs2_in;
	input [6:2] opcode_in;
	input [2:0] funct3_in;
	output branch_taken_out;

	// Use wires driven by combinational logic, NOT regs.
	// The previous implementation used 'reg' variables inside a case
	// statement where jal_out/jalr_out were only assigned in their own
	// case branches. In all other branches they retained their previous
	// value (X at startup), causing branch_taken to be X, which
	// corrupted next_pc -> iaddr_out -> instruction fetch.

	wire branch_out, jal_out, jalr_out;
	wire signed [31:0] rs1, rs2;
	assign rs1 = rs1_in;
	assign rs2 = rs2_in;

	// JAL and JALR are unconditional — opcode match is sufficient
	assign jal_out  = (opcode_in == 5'b11011);
	assign jalr_out = (opcode_in == 5'b11001);

	// Conditional branch: opcode match + condition evaluation
	assign branch_out = (opcode_in == 5'b11000) && (
		(funct3_in == 3'd0) ? (rs1_in == rs2_in)  :   // BEQ
		(funct3_in == 3'd1) ? (rs1_in != rs2_in)  :   // BNE
		(funct3_in == 3'd4) ? (rs1    <  rs2)     :   // BLT  (signed)
		(funct3_in == 3'd5) ? (rs1    >= rs2)     :   // BGE  (signed)
		(funct3_in == 3'd6) ? (rs1_in <  rs2_in)  :   // BLTU (unsigned)
		(funct3_in == 3'd7) ? (rs1_in >= rs2_in)  :   // BGEU (unsigned)
		1'b0
	);

	assign branch_taken_out = branch_out | jal_out | jalr_out;

endmodule