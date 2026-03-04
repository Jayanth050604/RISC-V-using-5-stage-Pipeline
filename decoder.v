module msrv32_decoder (
	input trap_taken_in, input funct7_5_in,
	input [6:0] opcode_in,
	input [2:0] funct3_in,
	input [1:0] iadder_out_1to0_in,
	output [2:0] wb_mux_sel_out,
	output [2:0] imm_type_out,
	output [2:0] csr_op_out, 
	output mem_wr_req_out,
	output [3:0] alu_opcode_out, 
	output [1:0] load_size_out, 
	output load_unsigned_out, alu_src_out, iadder_src_out,
	csr_wr_en_out, rf_wr_en_out, illegal_instr_out,
	misaligned_load_out, misaligned_store_out
	);

	parameter OP_BRANCH = 5'b11000,
	OP_JAL = 5'b11011,
	OP_JALR = 5'b11001,
	OP_LUI = 5'b01101,
	OP_AUIPC = 5'b00101,
	OP_OP = 5'b01100,
	OP_OP_IMM = 5'b00100,
	OP_LOAD = 5'b00000,
	OP_STORE = 5'b01000,
	OP_SYSTEM = 5'b11100,
	OP_MISC_MEM = 5'b00011;

	parameter F3_ADD = 3'b000,
	F3_SUB = 3'b000,
	F3_SLT = 3'b010,
	F3_SLTU = 3'b011,
	F3_AND = 3'b111,
	F3_OR = 3'b110,
	F3_XOR = 3'b100,
	F3_SLL = 3'b001,
	F3_SRL = 3'b101,
	F3_SRA = 3'b101;

	reg is_branch,
	is_jal,
	is_jalr,
	is_lui,
	is_auipc,
	is_op,
	is_op_imm,
	is_load,
	is_store,
	is_system,
	is_misc_mem;

	reg is_addi,
	is_slti,
	is_sltiu,
	is_andi,
	is_ori,
	is_xori;

	wire is_implemented_instr;
	wire mal_word;
	wire mal_half;
	wire misaligned;
	wire is_csr;

	always @(*) begin
		case(opcode_in[6:2])
		OP_BRANCH	: {is_branch,is_jal,is_jalr,is_lui,is_auipc,is_op,is_op_imm,is_load,is_store,is_system,is_misc_mem} = 11'b10000000000; 
		OP_JAL		: {is_branch,is_jal,is_jalr,is_lui,is_auipc,is_op,is_op_imm,is_load,is_store,is_system,is_misc_mem} = 11'b01000000000;
		OP_JALR		: {is_branch,is_jal,is_jalr,is_lui,is_auipc,is_op,is_op_imm,is_load,is_store,is_system,is_misc_mem} = 11'b00100000000;
		OP_LUI		: {is_branch,is_jal,is_jalr,is_lui,is_auipc,is_op,is_op_imm,is_load,is_store,is_system,is_misc_mem} = 11'b00010000000;
		OP_AUIPC	: {is_branch,is_jal,is_jalr,is_lui,is_auipc,is_op,is_op_imm,is_load,is_store,is_system,is_misc_mem} = 11'b00001000000;
		OP_OP		: {is_branch,is_jal,is_jalr,is_lui,is_auipc,is_op,is_op_imm,is_load,is_store,is_system,is_misc_mem} = 11'b00000100000;
		OP_OP_IMM	: {is_branch,is_jal,is_jalr,is_lui,is_auipc,is_op,is_op_imm,is_load,is_store,is_system,is_misc_mem} = 11'b00000010000;
		OP_LOAD		: {is_branch,is_jal,is_jalr,is_lui,is_auipc,is_op,is_op_imm,is_load,is_store,is_system,is_misc_mem} = 11'b00000001000;
		OP_STORE	: {is_branch,is_jal,is_jalr,is_lui,is_auipc,is_op,is_op_imm,is_load,is_store,is_system,is_misc_mem} = 11'b00000000100;
		OP_SYSTEM	: {is_branch,is_jal,is_jalr,is_lui,is_auipc,is_op,is_op_imm,is_load,is_store,is_system,is_misc_mem} = 11'b00000000010;
		OP_MISC_MEM	: {is_branch,is_jal,is_jalr,is_lui,is_auipc,is_op,is_op_imm,is_load,is_store,is_system,is_misc_mem} = 11'b00000000001;
		default		: {is_branch,is_jal,is_jalr,is_lui,is_auipc,is_op,is_op_imm,is_load,is_store,is_system,is_misc_mem} = 11'b00000000000;
		endcase
	end

	always @(*) begin
		case(funct3_in)
		F3_ADD	: {is_addi,is_slti,is_sltiu,is_andi,is_ori,is_xori} = {is_op_imm, 1'b0, 1'b0, 1'b0, 1'b0, 1'b0};
		F3_SLT	: {is_addi,is_slti,is_sltiu,is_andi,is_ori,is_xori} = {1'b0, is_op_imm, 1'b0, 1'b0, 1'b0, 1'b0};
		F3_SLTU	: {is_addi,is_slti,is_sltiu,is_andi,is_ori,is_xori} = {1'b0, 1'b0, is_op_imm, 1'b0, 1'b0, 1'b0};
		F3_AND	: {is_addi,is_slti,is_sltiu,is_andi,is_ori,is_xori} = {1'b0, 1'b0, 1'b0, is_op_imm, 1'b0, 1'b0};
		F3_OR	: {is_addi,is_slti,is_sltiu,is_andi,is_ori,is_xori} = {1'b0, 1'b0, 1'b0, 1'b0, is_op_imm, 1'b0};
		F3_XOR	: {is_addi,is_slti,is_sltiu,is_andi,is_ori,is_xori} = {1'b0, 1'b0, 1'b0, 1'b0, 1'b0, is_op_imm};
		default	: {is_addi,is_slti,is_sltiu,is_andi,is_ori,is_xori} = 6'b000000;
		endcase
	end

	//driven to the load unit
	assign load_size_out = funct3_in[1:0];
	assign load_unsigned_out = funct3_in[2];

	assign alu_src_out = opcode_in[5];

	//for system control operation; Driven to the csr file
	assign is_csr = is_system & (funct3_in[2] | funct3_in[1] | funct3_in[0]);
	assign csr_wr_en_out = is_csr;
	assign csr_op_out = funct3_in;

	assign iadder_src_out = is_load | is_store | is_jalr;
	assign rf_wr_en_out = is_lui | is_auipc | is_jal | is_jalr | is_op | is_load | is_csr | is_op_imm; // these operations require register file
	assign alu_opcode_out[2:0] = funct3_in;
	assign alu_opcode_out[3] = funct7_5_in & ~(is_addi | is_slti | is_sltiu | is_andi | is_ori | is_xori); //select b/w identical funct3 operations

	//selection for write back mux result
	assign wb_mux_sel_out[0] = is_load | is_auipc | is_jal | is_jalr;
	assign wb_mux_sel_out[1] = is_lui | is_auipc;
	assign wb_mux_sel_out[2] = is_csr | is_jal | is_jalr;

	//selecting the type of immediate based on the instruction type
	assign imm_type_out[0] = is_op_imm | is_load | is_jalr | is_branch | is_jal;
	assign imm_type_out[1] = is_store | is_branch | is_csr;
	assign imm_type_out[2] = is_lui | is_auipc | is_jal | is_csr;

	assign is_implemented_instr = is_branch | is_jal | is_jalr | is_lui | is_auipc | is_op | is_op_imm | is_load | is_store | is_system | is_misc_mem;

	//illegal instruction exception
	assign illegal_instr_out = ~opcode_in[1] | ~opcode_in[0] | ~is_implemented_instr;

	//misaligned load and store exception
	assign mal_word = funct3_in[1] & ~funct3_in[0] & (iadder_out_1to0_in[1] | iadder_out_1to0_in[0]);
	assign mal_half = ~funct3_in[1] & funct3_in[0] & iadder_out_1to0_in[0];
	assign misaligned = mal_word | mal_half;
	assign misaligned_store_out = is_store & misaligned;
	assign misaligned_load_out = is_load & misaligned;

	//write enable to memory (via store unit)
	assign mem_wr_req_out = is_store & ~misaligned & ~trap_taken_in;

endmodule
