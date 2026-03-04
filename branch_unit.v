module msrv32_branch_unit(rs1_in, rs2_in, opcode_in, funct3_in, branch_taken_out);
	input [31:0] rs1_in, rs2_in;
	input [6:2] opcode_in;
	input [2:0] funct3_in;
	output branch_taken_out;

	reg branch_out, jal_out, jalr_out;
	wire signed [31:0] rs1, rs2;
	assign rs1 = rs1_in;
	assign rs2 = rs2_in;

	always @(*) begin

		case(opcode_in)
		5'b11000: begin
			case(funct3_in)
			3'd0: branch_out = (rs1_in == rs2_in);
			3'd1: branch_out = (rs1_in != rs2_in);
			3'd4: branch_out = (rs1 < rs2);
			3'd5: branch_out = (rs1 >= rs2);
			3'd6: branch_out = (rs1_in < rs2_in);
			3'd7: branch_out = (rs1_in >= rs2_in);
			default: branch_out = 0;
			endcase
		end
		5'b11011: jal_out = 1;
		5'b11001: jalr_out = 1;
		default: begin
		branch_out = 0;
		jal_out = 0;
		jalr_out = 0;
		end
		endcase
	end

	assign branch_taken_out = branch_out | jal_out | jalr_out;

endmodule
