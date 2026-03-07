// =============================================================
//  tb_new.v  -  RV32I ALU Testbench
//
//  Forwarding is now handled correctly in top.v (wb_mux_out),
//  so NOP guards between LUI and dependent ADDI are removed.
// =============================================================

module tb;

reg clk = 0;
reg rst = 1;

always #5 clk = ~clk;

reg [31:0] instr       = 0;
reg        instr_ready = 1;
reg [31:0] dmdata_in   = 0;
reg        data_ready  = 1;
reg        hresp       = 0;
reg        eirq = 0, tirq = 0, sirq = 0;
reg [63:0] rc   = 0;

wire [31:0] imaddr, dmaddr, dmdata_out;
wire        dmwr_req;
wire [3:0]  dmwr_mask;
wire [1:0]  data_htrans;

reg [31:0] imem [0:255];

integer pass_count;
integer fail_count;
integer idx;

top DUT (
    .clk_in          (clk),
    .rst_in          (rst),
    .instr_in        (instr),
    .instr_hready_in (instr_ready),
    .dmdata_in       (dmdata_in),
    .rc_in           (rc),
    .data_hready_in  (data_ready),
    .hresp_in        (hresp),
    .eirq_in         (eirq),
    .tirq_in         (tirq),
    .sirq_in         (sirq),
    .dmaddr_out      (dmaddr),
    .dmdata_out      (dmdata_out),
    .dmwr_req_out    (dmwr_req),
    .dmwr_mask_out   (dmwr_mask),
    .data_htrans_out (data_htrans),
    .imaddr_out      (imaddr)
);

always @(posedge clk) begin
    if (rst) instr <= 32'h00000013;
    else     instr <= imem[imaddr[9:2]];
end

task check_reg;
    input integer regnum;
    input [31:0]  expected;
begin
    if (DUT.IRF.reg_file[regnum] === expected) begin
        pass_count = pass_count + 1;
        $display("PASS  x%0d = %0d", regnum, DUT.IRF.reg_file[regnum]);
    end else begin
        fail_count = fail_count + 1;
        $display("FAIL  x%0d expected=%0d actual=%0d",
                 regnum, expected, DUT.IRF.reg_file[regnum]);
    end
end
endtask

task fill_nop;
begin
    for (idx = 0; idx < 256; idx = idx + 1)
        imem[idx] = 32'h00000013;
end
endtask

task do_reset;
begin
    rst = 1;
    @(posedge clk);
    @(posedge clk);
    rst = 0;
end
endtask

// ------------------------------------------------------------------
// test_add / test_sub  (3 instructions, wait 7 cycles)
// ------------------------------------------------------------------
task test_add;
    input [31:0] a;
    input [31:0] b;
begin
    fill_nop;
    imem[0] = {a[11:0], 5'd0, 3'b000, 5'd1, 7'b0010011}; // addi x1,x0,a
    imem[1] = {b[11:0], 5'd0, 3'b000, 5'd2, 7'b0010011}; // addi x2,x0,b
    imem[2] = {7'b0000000, 5'd2, 5'd1, 3'b000, 5'd3, 7'b0110011}; // add x3,x1,x2
    do_reset;
    repeat(7) @(posedge clk);
    check_reg(3, a + b);
end
endtask

task test_sub;
    input [31:0] a;
    input [31:0] b;
begin
    fill_nop;
    imem[0] = {a[11:0], 5'd0, 3'b000, 5'd1, 7'b0010011}; // addi x1,x0,a
    imem[1] = {b[11:0], 5'd0, 3'b000, 5'd2, 7'b0010011}; // addi x2,x0,b
    imem[2] = {7'b0100000, 5'd2, 5'd1, 3'b000, 5'd3, 7'b0110011}; // sub x3,x1,x2
    do_reset;
    repeat(7) @(posedge clk);
    check_reg(3, a - b);
end
endtask

// ------------------------------------------------------------------
// test_logic
//   Loads a->x1, b->x2 using addi or lui+addi (no NOP needed now
//   that forwarding uses wb_mux_out).
//   Wait = n_instructions + 4 cycles.
// ------------------------------------------------------------------
task test_logic;
    input [31:0] a;
    input [31:0] b;
    reg [19:0] a_upper, b_upper;
    reg [11:0] a_lower, b_lower;
    integer    n;
begin
    fill_nop;
    n = 0;

    a_lower = a[11:0];
    a_upper = a[11] ? ((a[31:12] + 1) & 20'hFFFFF) : a[31:12];
    if (a_upper != 0) begin
        imem[n] = {a_upper, 5'd1, 7'b0110111};                     n=n+1; // lui x1
        imem[n] = {a_lower, 5'd1, 3'b000, 5'd1, 7'b0010011};       n=n+1; // addi x1,x1,lo
    end else begin
        imem[n] = {a_lower, 5'd0, 3'b000, 5'd1, 7'b0010011};       n=n+1; // addi x1,x0,a
    end

    b_lower = b[11:0];
    b_upper = b[11] ? ((b[31:12] + 1) & 20'hFFFFF) : b[31:12];
    if (b_upper != 0) begin
        imem[n] = {b_upper, 5'd2, 7'b0110111};                     n=n+1; // lui x2
        imem[n] = {b_lower, 5'd2, 3'b000, 5'd2, 7'b0010011};       n=n+1; // addi x2,x2,lo
    end else begin
        imem[n] = {b_lower, 5'd0, 3'b000, 5'd2, 7'b0010011};       n=n+1; // addi x2,x0,b
    end

    imem[n] = 32'h0020F1B3; n=n+1; // and x3, x1, x2
    imem[n] = 32'h0020E233; n=n+1; // or  x4, x1, x2
    imem[n] = 32'h0020C2B3; n=n+1; // xor x5, x1, x2

    do_reset;
    repeat(n + 4) @(posedge clk);
    check_reg(3, a & b);
    check_reg(4, a | b);
    check_reg(5, a ^ b);
end
endtask

// ------------------------------------------------------------------
// test_shift
// ------------------------------------------------------------------
task test_shift;
    input [31:0] a;
    input [4:0]  sh;
    reg [19:0] a_upper;
    reg [11:0] a_lower;
    integer    n;
begin
    fill_nop;
    n = 0;

    a_lower = a[11:0];
    a_upper = a[11] ? ((a[31:12] + 1) & 20'hFFFFF) : a[31:12];
    if (a_upper != 0) begin
        imem[n] = {a_upper, 5'd1, 7'b0110111};                     n=n+1; // lui x1
        imem[n] = {a_lower, 5'd1, 3'b000, 5'd1, 7'b0010011};       n=n+1; // addi x1,x1,lo
    end else begin
        imem[n] = {a_lower, 5'd0, 3'b000, 5'd1, 7'b0010011};       n=n+1; // addi x1,x0,a
    end

    imem[n] = {{7'b0, sh}, 5'd0, 3'b000, 5'd2, 7'b0010011};        n=n+1; // addi x2,x0,sh

    imem[n] = 32'h002091B3; n=n+1; // sll x3, x1, x2
    imem[n] = 32'h0020D233; n=n+1; // srl x4, x1, x2
    imem[n] = 32'h4020D2B3; n=n+1; // sra x5, x1, x2

    do_reset;
    repeat(n + 4) @(posedge clk);
    check_reg(3, a << sh);
    check_reg(4, a >> sh);
    check_reg(5, $signed(a) >>> sh);
end
endtask

// ------------------------------------------------------------------
// test_compare
// ------------------------------------------------------------------
task test_compare;
    input [31:0] a;
    input [31:0] b;
    reg [19:0] a_upper, b_upper;
    reg [11:0] a_lower, b_lower;
    integer    n;
begin
    fill_nop;
    n = 0;

    a_lower = a[11:0];
    a_upper = a[11] ? ((a[31:12] + 1) & 20'hFFFFF) : a[31:12];
    if (a_upper != 0) begin
        imem[n] = {a_upper, 5'd1, 7'b0110111};                     n=n+1;
        imem[n] = {a_lower, 5'd1, 3'b000, 5'd1, 7'b0010011};       n=n+1;
    end else begin
        imem[n] = {a_lower, 5'd0, 3'b000, 5'd1, 7'b0010011};       n=n+1;
    end

    b_lower = b[11:0];
    b_upper = b[11] ? ((b[31:12] + 1) & 20'hFFFFF) : b[31:12];
    if (b_upper != 0) begin
        imem[n] = {b_upper, 5'd2, 7'b0110111};                     n=n+1;
        imem[n] = {b_lower, 5'd2, 3'b000, 5'd2, 7'b0010011};       n=n+1;
    end else begin
        imem[n] = {b_lower, 5'd0, 3'b000, 5'd2, 7'b0010011};       n=n+1;
    end

    imem[n] = 32'h0020A1B3; n=n+1; // slt  x3, x1, x2
    imem[n] = 32'h0020B233; n=n+1; // sltu x4, x1, x2

    do_reset;
    repeat(n + 4) @(posedge clk);
    check_reg(3, ($signed(a) < $signed(b)) ? 32'd1 : 32'd0);
    check_reg(4, (a < b)                   ? 32'd1 : 32'd0);
end
endtask

// ------------------------------------------------------------------
// Main stimulus
// ------------------------------------------------------------------
initial begin
    pass_count = 0;
    fail_count = 0;

    fill_nop;
    rst = 1;
    repeat(4) @(posedge clk);
    rst = 0;
    repeat(2) @(posedge clk);

    $display("\n===== RV32I ALU TEST START =====\n");

    test_add(5,   2);
    test_add(100, 25);
    test_add(-4,  10);

    test_sub(10,   5);
    test_sub(0,    5);
    test_sub(-10, -3);

    test_logic(5,            2);
    test_logic(32'hFFFF0000, 32'h00FF00FF);

    test_shift(5,            1);
    test_shift(32'h80000000, 2);

    test_compare(-4,  5);
    test_compare(10,  20);
    test_compare(20,  10);

    $display("\n================================");
    $display("TOTAL PASSED : %0d", pass_count);
    $display("TOTAL FAILED : %0d", fail_count);
    $display("================================\n");

    $finish;
end

endmodule