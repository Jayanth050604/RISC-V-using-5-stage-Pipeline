module msrv32_store_unit( funct3_in, iadder_in, rs2_in, mem_wr_req_in, ahb_ready_in, dmdata_out, dmaddr_out, dmwr_mask_out, dmwr_req_out, ahb_trans_out);
input [31:0] iadder_in, rs2_in;
input [1:0] funct3_in;
input mem_wr_req_in, ahb_ready_in;
output reg [31:0] dmdata_out, dmaddr_out;
output reg [3:0] dmwr_mask_out;
output reg [1:0] ahb_trans_out;
output reg dmwr_req_out;
reg [3:0] byte_wr_mask, half_wr_mask, store_byte, store_half;

always @(*) begin

dmdata_out = 0;
dmaddr_out = 0;
dmwr_mask_out = 0;
ahb_trans_out = 0;
dmwr_mask_out = 4'b0000;
ahb_trans_out = 2'b00;

case (ahb_ready_in)
1'b0: ahb_trans_out = 2'b00;
1'b1: ahb_trans_out = 2'b01;
endcase

case (iadder_in[1:0])
2'b00: byte_wr_mask = {3'b0, mem_wr_req_in};
2'b01: byte_wr_mask = {2'b0,mem_wr_req_in,1'b0};
2'b10: byte_wr_mask = {1'b0,mem_wr_req_in,2'b0};
2'b11: byte_wr_mask = {mem_wr_req_in,3'b0};
endcase

case (iadder_in[1])
1'b0: half_wr_mask = {2'b0,{2{mem_wr_req_in}}};
1'b1: half_wr_mask = {{2{mem_wr_req_in}},2'b0};
endcase

case (funct3_in)
2'b00: dmwr_mask_out = byte_wr_mask;
2'b01: dmwr_mask_out = half_wr_mask;
2'b10: dmwr_mask_out = {4'b1};
2'b11: dmwr_mask_out = {4'b1};
endcase

case (iadder_in[1])
1'b0: store_half = {16'b0,rs2_in[16:0]};
1'b1: store_half = {rs2_in[16:0],16'b0};
endcase

case (funct3_in)
2'b00: store_byte = {24'b0,rs2_in[7:0]};
2'b01: store_byte = {16'b0,rs2_in[7:0],8'b0};
2'b10: store_byte = {8'b0,rs2_in[7:0],16'b0};
2'b11: store_byte = {rs2_in[7:0],24'b0};
endcase

if( ahb_ready_in == 1'b1 ) begin
case (funct3_in[1:0])
2'b00: dmdata_out = store_byte;
2'b01: dmdata_out = store_half;
2'b10,2'b11: dmdata_out = rs2_in;
endcase
end
else begin
dmdata_out = dmdata_out;
end

dmaddr_out = {iadder_in[31:2],2'b0};
dmwr_req_out = mem_wr_req_in;

end
endmodule
