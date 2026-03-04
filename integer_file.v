module msrv32_integer_file(
    input mp_clk_in, 
    input mp_rst_in, 
    input [4:0] rs_1_addr_in, 
    input [4:0] rs_2_addr_in, 
    input [4:0] rd_addr_in, 
    input wr_en_in, 
    input [31:0] rd_in, 
    output reg [31:0] rs_1_out, 
    output reg [31:0] rs_2_out
);

    reg [31:0] reg_file [31:0];
    wire [31:0] rs1_data, rs2_data;
    integer i;
    
    // Read from register file (combinational)
    assign rs1_data = (rs_1_addr_in == 0) ? 32'h0 : reg_file[rs_1_addr_in];
    assign rs2_data = (rs_2_addr_in == 0) ? 32'h0 : reg_file[rs_2_addr_in];
    
    // Write operation (sequential)
    always @(posedge mp_clk_in) begin
        if (mp_rst_in) begin
            for (i = 0; i < 32; i = i + 1) 
                reg_file[i] <= 32'h0;
        end
        else if (wr_en_in && rd_addr_in != 0) begin
            reg_file[rd_addr_in] <= rd_in;
        end
    end
    
    // Output with forwarding (combinational)
    always @(*) begin
        if (mp_rst_in) begin
            rs_1_out = 32'h0;
            rs_2_out = 32'h0;
        end
        else begin
            // Forwarding logic
            if (wr_en_in && rs_1_addr_in == rd_addr_in && rd_addr_in != 0)
                rs_1_out = rd_in;
            else
                rs_1_out = rs1_data;
                
            if (wr_en_in && rs_2_addr_in == rd_addr_in && rd_addr_in != 0)
                rs_2_out = rd_in;
            else
                rs_2_out = rs2_data;
        end
    end

endmodule
