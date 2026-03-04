module msrv32_wb_mux_out (alu_result_in, lu_output_in, imm_reg_in, iadder_out_reg_in, csr_data_in, pc_plus_4_reg_in, wb_mux_sel_reg, wb_mux_out);
input [31:0] lu_output_in, imm_reg_in, iadder_out_reg_in, csr_data_in, pc_plus_4_reg_in, alu_result_in;
input [2:0] wb_mux_sel_reg;
output reg [31:0] wb_mux_out;

always @(*) begin
	case(wb_mux_sel_reg)
	3'd1: wb_mux_out = lu_output_in;
	3'd2: wb_mux_out = imm_reg_in;
	3'd3: wb_mux_out = iadder_out_reg_in;
	3'd4: wb_mux_out = csr_data_in;
	3'd5: wb_mux_out = pc_plus_4_reg_in;
	default: wb_mux_out = alu_result_in;
	endcase
end
endmodule
