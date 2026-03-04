module msrv32_wr_en_generator( flush_in, rf_wren_reg_in, csr_wren_reg_in, wren_int_file_out, wren_csr_file_out);
input flush_in, rf_wren_reg_in, csr_wren_reg_in;
output wren_int_file_out, wren_csr_file_out;

assign wren_csr_file_out = (flush_in) ? 1'b0 : csr_wren_reg_in;
assign wren_int_file_out = (flush_in) ? 1'b0 : rf_wren_reg_in;
endmodule
