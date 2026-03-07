module integer_file(mp_clk_in, mp_rst_in, rs_2_addr_in, rd_addr_in, wr_en_in, rd_in, rs_1_addr_in, rs_1_out, rs_2_out);
input [31:0] rd_in;
input [4:0] rs_1_addr_in, rs_2_addr_in, rd_addr_in;
input mp_clk_in, mp_rst_in, wr_en_in;
output [31:0] rs_1_out, rs_2_out;

reg [31:0] reg_file [31:0];
integer i;

// Write port: clocked, synchronous reset
always @(posedge mp_clk_in) begin
    if (mp_rst_in) begin
        for (i = 0; i < 32; i = i + 1)
            reg_file[i] <= 32'h0;
    end else if (wr_en_in && rd_addr_in != 0) begin
        reg_file[rd_addr_in] <= rd_in;
        $display("Write reg_file[%d] = %h", rd_addr_in, rd_in);
    end
end

// Read ports: combinational with write-through forwarding
assign rs_1_out = (rs_1_addr_in == 0)                              ? 32'h0 :
                  (wr_en_in && rs_1_addr_in == rd_addr_in)         ? rd_in :
                  reg_file[rs_1_addr_in];

assign rs_2_out = (rs_2_addr_in == 0)                              ? 32'h0 :
                  (wr_en_in && rs_2_addr_in == rd_addr_in)         ? rd_in :
                  reg_file[rs_2_addr_in];

endmodule