module msrv32_load_unit(ahb_resp_in, dmdata_in, iadder_in, load_unsigned_in, load_size_in, lu_output_out);
input ahb_resp_in, load_unsigned_in;
input [1:0] iadder_in, load_size_in;
input [31:0] dmdata_in;
output [31:0] lu_output_out;

wire [23:0] byte_ext;
wire [15:0] half_ext, data_half;
reg [7:0] data_byte;
reg [31:0] lu_out_wire;

always @(*) begin
case(iadder_in[1:0])
2'b00: data_byte = dmdata_in[7:0];
2'b01: data_byte = dmdata_in[15:8];
2'b10: data_byte = dmdata_in[23:16];
2'b11: data_byte = dmdata_in[31:24];
default: data_byte = 8'b0;
endcase
end

//load half word data
assign data_half = (iadder_in[1]) ? dmdata_in[31:16] : dmdata_in[15:0];

//sign extension
assign byte_ext = (load_unsigned_in) ? 24'b0 : {24{data_byte[7]}};
assign half_ext = (load_unsigned_in) ? 16'b0 : {16{data_half[15]}};

always @(*) begin
	case(load_size_in)
	2'b00: lu_out_wire = {byte_ext,data_byte};
	2'b01: lu_out_wire = {half_ext,data_half};
	2'b10: lu_out_wire = dmdata_in;
	2'b11: lu_out_wire = dmdata_in;
	default: lu_out_wire = 32'b0;
	endcase
end

assign lu_output_out = (ahb_resp_in) ? 32'bz : lu_out_wire;

endmodule
