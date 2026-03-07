module alu(
	input [31:0] op_1_in,
	input [31:0] op_2_in,
	input [3:0] opcode_in,
	output reg [31:0] result_out
);

	function [31:0] sanitize(input [31:0] in);
        integer i;
        begin
            for (i = 0; i < 32; i = i + 1) begin
                sanitize[i] = (in[i] === 1'bz) ? 1'b0 : in[i];
            end
        end
    endfunction
	
	wire [31:0] op_1 = sanitize(op_1_in);
	wire [31:0] op_2 = sanitize(op_2_in);

	wire signed [31:0] op1_signed = op_1;
	wire signed [31:0] op2_signed = op_2;

	always @(*) begin
		case(opcode_in[2:0])
			3'd0: result_out = (opcode_in[3]) ? {op1_signed - op2_signed} : {op1_signed + op2_signed};
			3'd1: result_out = op_1 << op_2[4:0];
			3'd2: result_out = (op1_signed < op2_signed) ? 32'b01 : 32'b0;
			3'd3: result_out = (op_1 < op_2) ? 32'b01 : 32'b0;
			3'd4: result_out = op_1 ^ op_2;
			3'd5: begin
				if (opcode_in[3]) begin
					// SRA - Arithmetic Right Shift
					result_out = op1_signed >>> op_2[4:0];
				end else begin
					// SRL - Logical Right Shift
					result_out = op_1 >> op_2[4:0];
				end
			end
			3'd6: result_out = op_1 | op_2;
			3'd7: result_out = op_1 & op_2;
		endcase
	end

endmodule