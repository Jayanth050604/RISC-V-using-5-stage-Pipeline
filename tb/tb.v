module tb;

reg clk = 0;
reg rst = 1;

// instruction memory
// reg [31:0] imem [0:31];

// data memory
reg [31:0] dmem [0:31];

// DUT connections
wire [31:0] imaddr;
wire [31:0] dmaddr;
wire [31:0] dmdata_out;
wire        dmwr_req;
wire [3:0]  dmwr_mask;
wire [1:0]  data_htrans;

reg [31:0] instr = 32'b0;
reg instr_ready = 1;

reg [31:0] dmdata_in;
reg data_ready = 1;
reg hresp = 0;

reg eirq = 0;
reg tirq = 0;
reg sirq = 0;

reg [63:0] rc = 0;

// clock
always #5 clk = ~clk;

// DUT
top DUT (
    .clk_in(clk),
    .rst_in(rst),
    .instr_in(instr),
    .instr_hready_in(instr_ready),
    .dmdata_in(dmdata_in),
    .rc_in(rc),
    .data_hready_in(data_ready),
    .hresp_in(hresp),
    .eirq_in(eirq),
    .tirq_in(tirq),
    .sirq_in(sirq),
    .dmaddr_out(dmaddr),
    .dmdata_out(dmdata_out),
    .dmwr_req_out(dmwr_req),
    .dmwr_mask_out(dmwr_mask),
    .data_htrans_out(data_htrans),
    .imaddr_out(imaddr)
);

// instruction fetch
always @(posedge clk) begin
    if (rst)
        instr <= 32'b0;
    else
        instr <= imem[imaddr[6:2]];
end

// data memory
always @(posedge clk) begin
    if (dmwr_req)
        dmem[dmaddr[6:2]] <= dmdata_out;

    dmdata_in <= dmem[dmaddr[6:2]];
end

// ================= DEBUG PRINT =================
always @(posedge clk) begin
    if (!rst) begin
	$display("PC=%h | rd3=%0d | rf_wr_en=%b | alu_src=%b | rs1=%h | rs2=%h | imm=%h | alu_opcode=%0d | alu=%h | wb=%h | x1=%0d x2=%0d x3=%0d | x4=%0d x5=%0d x6=%0d",
	    imaddr,
	    DUT.rd_addr_reg,
	    DUT.rf_wr_en_reg,
	    DUT.alu_src_reg,
	    DUT.rs1_reg,
	    DUT.rs2_reg,
	    DUT.imm_reg,
	    DUT.alu_opcode_reg,
	    DUT.alu_result,
	    DUT.wb_mux_out,
	    DUT.IRF.reg_file[1],
	    DUT.IRF.reg_file[2],
	    DUT.IRF.reg_file[3],
	    DUT.IRF.reg_file[4],
	    DUT.IRF.reg_file[5],
	    DUT.IRF.reg_file[6]
	);
    end
end
// ===============================================

reg [31:0] imem [0:63];

integer i;
reg [31:0] pass_count, fail_count;

initial begin
    // program to test all arithmetic and logical instructions
    imem[0] = 32'h00500093; // addi x1, x0, 5
    imem[1] = 32'h00200113; // addi x2, x0, 2
    imem[2] = 32'hFFC00313; // addi x6, x0, -4
    imem[3] = 32'h002081B3; // add x3, x1, x2
    imem[4] = 32'h40208233; // sub x4, x1, x2
    imem[5] = 32'h002092B3; // sll x5, x1, x2
    imem[6] = 32'h0020D3B3; // srl x7, x1, x2
    imem[7] = 32'h0020F4B3; // and x9, x1, x2
    imem[8] = 32'h0020E533; // or x10, x1, x2
    imem[9] = 32'h0020C5B3; // xor x11, x1, x2
    imem[10] = 32'h0013A633; // slt x12, x6, x1
    imem[11] = 32'h40235433; // sra x8, x6, x2
    imem[12] = 32'h001336B3; // sltu x13, x6, x1

    #50 rst = 0;

    #2000; // wait for execution

    pass_count = 0;
    fail_count = 0;

    $display("Arithmetic and Logical Instructions Test Report:");
    $display("Register | Expected | Actual | Result");

    if (DUT.IRF.reg_file[1] == 5) begin pass_count++; $display("x1       | 5       | %d     | PASS", DUT.IRF.reg_file[1]); end
    else begin fail_count++; $display("x1       | 5       | %d     | FAIL", DUT.IRF.reg_file[1]); end

    if (DUT.IRF.reg_file[2] == 2) begin pass_count++; $display("x2       | 2       | %d     | PASS", DUT.IRF.reg_file[2]); end
    else begin fail_count++; $display("x2       | 2       | %d     | FAIL", DUT.IRF.reg_file[2]); end

    if (DUT.IRF.reg_file[3] == 7) begin pass_count++; $display("x3 (ADD) | 7       | %d     | PASS", DUT.IRF.reg_file[3]); end
    else begin fail_count++; $display("x3 (ADD) | 7       | %d     | FAIL", DUT.IRF.reg_file[3]); end

    if (DUT.IRF.reg_file[4] == 3) begin pass_count++; $display("x4 (SUB) | 3       | %d     | PASS", DUT.IRF.reg_file[4]); end
    else begin fail_count++; $display("x4 (SUB) | 3       | %d     | FAIL", DUT.IRF.reg_file[4]); end

    if (DUT.IRF.reg_file[5] == 20) begin pass_count++; $display("x5 (SLL) | 20      | %d     | PASS", DUT.IRF.reg_file[5]); end
    else begin fail_count++; $display("x5 (SLL) | 20      | %d     | FAIL", DUT.IRF.reg_file[5]); end

    if (DUT.IRF.reg_file[6] == -4) begin pass_count++; $display("x6       | -4      | %d     | PASS", DUT.IRF.reg_file[6]); end
    else begin fail_count++; $display("x6       | -4      | %d     | FAIL", DUT.IRF.reg_file[6]); end

    if (DUT.IRF.reg_file[7] == 1) begin pass_count++; $display("x7 (SRL) | 1       | %d     | PASS", DUT.IRF.reg_file[7]); end
    else begin fail_count++; $display("x7 (SRL) | 1       | %d     | FAIL", DUT.IRF.reg_file[7]); end

    if (DUT.IRF.reg_file[8] == -1) begin pass_count++; $display("x8 (SRA) | -1      | %d     | PASS", DUT.IRF.reg_file[8]); end
    else begin fail_count++; $display("x8 (SRA) | -1      | %d     | FAIL", DUT.IRF.reg_file[8]); end

    if (DUT.IRF.reg_file[9] == 0) begin pass_count++; $display("x9 (AND) | 0       | %d     | PASS", DUT.IRF.reg_file[9]); end
    else begin fail_count++; $display("x9 (AND) | 0       | %d     | FAIL", DUT.IRF.reg_file[9]); end

    if (DUT.IRF.reg_file[10] == 7) begin pass_count++; $display("x10 (OR) | 7       | %d     | PASS", DUT.IRF.reg_file[10]); end
    else begin fail_count++; $display("x10 (OR) | 7       | %d     | FAIL", DUT.IRF.reg_file[10]); end

    if (DUT.IRF.reg_file[11] == 7) begin pass_count++; $display("x11 (XOR)| 7       | %d     | PASS", DUT.IRF.reg_file[11]); end
    else begin fail_count++; $display("x11 (XOR)| 7       | %d     | FAIL", DUT.IRF.reg_file[11]); end

    if (DUT.IRF.reg_file[12] == 1) begin pass_count++; $display("x12 (SLT)| 1       | %d     | PASS", DUT.IRF.reg_file[12]); end
    else begin fail_count++; $display("x12 (SLT)| 1       | %d     | FAIL", DUT.IRF.reg_file[12]); end

    if (DUT.IRF.reg_file[13] == 0) begin pass_count++; $display("x13 (SLTU)| 0       | %d     | PASS", DUT.IRF.reg_file[13]); end
    else begin fail_count++; $display("x13 (SLTU)| 0       | %d     | FAIL", DUT.IRF.reg_file[13]); end

    $display("\nTotal: Passed %d, Failed %d", pass_count, fail_count);

    $finish;
end

endmodule
