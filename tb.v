//============================================================================
// Testbench: msrv32_top_tb.v
// Description: Comprehensive testbench for MSRV32 RV32I processor
// Tests basic instructions: ADD, SUB, AND, OR, XOR, LW, SW, BEQ, JAL
//============================================================================

module msrv32_top_tb;

    // Clock and reset
    reg clk;
    reg rst;
    
    // Instruction memory interface
    reg [31:0] instr_mem [0:1023];  // 4KB instruction memory
    reg [31:0] instr_out;
    reg instr_hready;
    
    // Data memory interface
    reg [31:0] data_mem [0:1023];   // 4KB data memory
    reg [31:0] data_read_out;
    reg data_hready;
    reg hresp;
    
    // Interrupt inputs
    reg eirq;
    reg tirq;
    reg sirq;
    
    // Real-time counter
    reg [63:0] rc;
    
    // Processor outputs
    wire [31:0] imaddr;
    wire [31:0] dmaddr;
    wire [31:0] dmdata;
    wire dmwr_req;
    wire [3:0] dmwr_mask;
    wire [1:0] data_htrans;
    
    // Instantiate the top module
    msrv32_top DUT (
        .clk_in(clk),
        .rst_in(rst),
        .instr_in(instr_out),
        .instr_hready_in(instr_hready),
        .dmdata_in(data_read_out),
        .rc_in(rc),
        .data_hready_in(data_hready),
        .hresp_in(hresp),
        .eirq_in(eirq),
        .tirq_in(tirq),
        .sirq_in(sirq),
        .dmaddr_out(dmaddr),
        .dmdata_out(dmdata),
        .dmwr_req_out(dmwr_req),
        .dmwr_mask_out(dmwr_mask),
        .data_htrans_out(data_htrans),
        .imaddr_out(imaddr)
    );
    
    // Clock generation: 10ns period
    always #5 clk = ~clk;
    
    // Helper tasks
    task reset_processor;
        begin
            rst = 1;
            #20;
            rst = 0;
            #10;
        end
    endtask
    
    task wait_for_cycles(input integer cycles);
        integer i;
        for (i = 0; i < cycles; i = i + 1) begin
            @(posedge clk);
        end
    endtask
    
    // Monitor internal signals
    wire [31:0] pc = DUT.pc;
    wire [31:0] instruction = DUT.instr_in;
    wire [31:0] rs1_val = DUT.rs1;
    wire [31:0] rs2_val = DUT.rs2;
    wire [31:0] alu_result = DUT.alu_result;
    wire branch_taken = DUT.branch_taken;
    wire trap_taken = DUT.trap_taken;
    
    // Initialize memory with test program
    task load_test_program;
        integer i;
        begin
            // Clear memories
            for (i = 0; i < 1024; i = i + 1) begin
                instr_mem[i] = 32'h00000013;  // NOP (addi x0,x0,0)
                data_mem[i] = 32'h00000000;
            end
            
            // Test Program 1: Basic arithmetic and logic operations
            // Address 0x00: addi x1, x0, 10    // x1 = 10
            instr_mem[0] = 32'h00a00093;
            // Address 0x04: addi x2, x0, 20    // x2 = 20
            instr_mem[1] = 32'h01400113;
            // Address 0x08: add x3, x1, x2     // x3 = x1 + x2 = 30
            instr_mem[2] = 32'h002081b3;
            // Address 0x0C: sub x4, x2, x1     // x4 = x2 - x1 = 10
            instr_mem[3] = 32'h40110213;
            // Address 0x10: and x5, x1, x2     // x5 = x1 & x2
            instr_mem[4] = 32'h0020f2b3;
            // Address 0x14: or x6, x1, x2      // x6 = x1 | x2
            instr_mem[5] = 32'h0020e333;
            // Address 0x18: xor x7, x1, x2     // x7 = x1 ^ x2
            instr_mem[6] = 32'h0020c3b3;
            // Address 0x1C: slli x8, x1, 2     // x8 = x1 << 2 = 40
            instr_mem[7] = 32'h00209413;
            // Address 0x20: addi x10, x0, 100  // x10 = 100 (base address for store)
            instr_mem[8] = 32'h06400513;
            
            // Test Program 2: Load and store operations
            // Address 0x24: sw x1, 0(x10)      // Store x1 to memory[100]
            instr_mem[9] = 32'h00152023;
            // Address 0x28: sw x2, 4(x10)      // Store x2 to memory[104]
            instr_mem[10] = 32'h00252223;
            // Address 0x2C: lw x11, 0(x10)     // Load x11 from memory[100]
            instr_mem[11] = 32'h00052583;
            // Address 0x30: lw x12, 4(x10)     // Load x12 from memory[104]
            instr_mem[12] = 32'h00452603;
            // Address 0x34: add x13, x11, x12  // x13 = x11 + x12 = 30
            instr_mem[13] = 32'h00c586b3;
            
            // Test Program 3: Branch operations
            // Address 0x38: addi x14, x0, 5    // x14 = 5
            instr_mem[14] = 32'h00500713;
            // Address 0x3C: addi x15, x0, 5    // x15 = 5
            instr_mem[15] = 32'h00500793;
            // Address 0x40: beq x14, x15, 12   // Branch to 0x4C if equal
            instr_mem[16] = 32'h00f70863;
            // Address 0x44: addi x16, x0, 1    // Should be skipped if branch taken
            instr_mem[17] = 32'h00100813;
            // Address 0x48: addi x17, x0, 2    // Should be skipped if branch taken
            instr_mem[18] = 32'h00200893;
            // Address 0x4C: addi x18, x0, 3    // x18 = 3 (target of branch)
            instr_mem[19] = 32'h00300913;
            
            // Test Program 4: Jump operations
            // Address 0x50: jal x19, 20        // Jump to 0x64, save return addr in x19
            instr_mem[20] = 32'h014009ef;
            // Address 0x54: addi x20, x0, 4    // Should be skipped
            instr_mem[21] = 32'h00400a13;
            // Address 0x58: addi x21, x0, 5    // Should be skipped
            instr_mem[22] = 32'h00500a93;
            // Address 0x5C: addi x22, x0, 6    // Should be skipped
            instr_mem[23] = 32'h00600b13;
            // Address 0x60: addi x23, x0, 7    // Should be skipped
            instr_mem[24] = 32'h00700b93;
            // Address 0x64: addi x24, x0, 8    // x24 = 8 (target of jal)
            instr_mem[25] = 32'h00800c13;
            // Address 0x68: jalr x25, x19, 0   // Return using jalr
            instr_mem[26] = 32'h00098ce7;
            // Address 0x6C: addi x26, x0, 9    // x26 = 9 (after return)
            instr_mem[27] = 32'h00900d13;
            
            // End program - infinite loop
            // Address 0x70: beq x0, x0, -4     // Loop to same address
            instr_mem[28] = 32'hfe000ee3;
            
            $display("Test program loaded successfully");
        end
    endtask
    
    // Monitor register file contents
    task display_registers;
        integer i;
        begin
            $display("\n=== Register File Contents ===");
            $display("x1 (ra)  = %0d (0x%h)", DUT.IRF.reg_file[1], DUT.IRF.reg_file[1]);
            $display("x2 (sp)  = %0d (0x%h)", DUT.IRF.reg_file[2], DUT.IRF.reg_file[2]);
            $display("x3 (gp)  = %0d (0x%h)", DUT.IRF.reg_file[3], DUT.IRF.reg_file[3]);
            $display("x4 (tp)  = %0d (0x%h)", DUT.IRF.reg_file[4], DUT.IRF.reg_file[4]);
            $display("x5 (t0)  = %0d (0x%h)", DUT.IRF.reg_file[5], DUT.IRF.reg_file[5]);
            $display("x6 (t1)  = %0d (0x%h)", DUT.IRF.reg_file[6], DUT.IRF.reg_file[6]);
            $display("x7 (t2)  = %0d (0x%h)", DUT.IRF.reg_file[7], DUT.IRF.reg_file[7]);
            $display("x8 (s0)  = %0d (0x%h)", DUT.IRF.reg_file[8], DUT.IRF.reg_file[8]);
            $display("x10(a0)  = %0d (0x%h)", DUT.IRF.reg_file[10], DUT.IRF.reg_file[10]);
            $display("x11(a1)  = %0d (0x%h)", DUT.IRF.reg_file[11], DUT.IRF.reg_file[11]);
            $display("x12(a2)  = %0d (0x%h)", DUT.IRF.reg_file[12], DUT.IRF.reg_file[12]);
            $display("x13(a3)  = %0d (0x%h)", DUT.IRF.reg_file[13], DUT.IRF.reg_file[13]);
            $display("x14(a4)  = %0d (0x%h)", DUT.IRF.reg_file[14], DUT.IRF.reg_file[14]);
            $display("x15(a5)  = %0d (0x%h)", DUT.IRF.reg_file[15], DUT.IRF.reg_file[15]);
            $display("x18(s2)  = %0d (0x%h)", DUT.IRF.reg_file[18], DUT.IRF.reg_file[18]);
            $display("x19(s3)  = %0d (0x%h)", DUT.IRF.reg_file[19], DUT.IRF.reg_file[19]);
            $display("x24(s8)  = %0d (0x%h)", DUT.IRF.reg_file[24], DUT.IRF.reg_file[24]);
            $display("x25(s9)  = %0d (0x%h)", DUT.IRF.reg_file[25], DUT.IRF.reg_file[25]);
            $display("x26(s10) = %0d (0x%h)", DUT.IRF.reg_file[26], DUT.IRF.reg_file[26]);
        end
    endtask
    
    // Monitor data memory contents
    task display_memory;
        integer i;
        begin
            $display("\n=== Data Memory Contents (addresses 100-120) ===");
            for (i = 100; i < 120; i = i + 4) begin
                $display("mem[%0d] = %0d (0x%h)", i, data_mem[i>>2], data_mem[i>>2]);
            end
        end
    endtask
    
    // Check results against expected values
    task check_results;
        begin
            $display("\n=== Test Results Verification ===");
            
            // Test 1: Arithmetic
            if (DUT.IRF.reg_file[1] == 10)
                $display("PASS: x1 = 10");
            else
                $display("FAIL: x1 = %0d (expected 10)", DUT.IRF.reg_file[1]);
                
            if (DUT.IRF.reg_file[2] == 20)
                $display("PASS: x2 = 20");
            else
                $display("FAIL: x2 = %0d (expected 20)", DUT.IRF.reg_file[2]);
                
            if (DUT.IRF.reg_file[3] == 30)
                $display("PASS: x3 = 30 (ADD)");
            else
                $display("FAIL: x3 = %0d (expected 30)", DUT.IRF.reg_file[3]);
                
            if (DUT.IRF.reg_file[4] == 10)
                $display("PASS: x4 = 10 (SUB)");
            else
                $display("FAIL: x4 = %0d (expected 10)", DUT.IRF.reg_file[4]);
                
            if (DUT.IRF.reg_file[5] == (10 & 20))
                $display("PASS: x5 = %0d (AND)", DUT.IRF.reg_file[5]);
            else
                $display("FAIL: x5 = %0d (expected %0d)", DUT.IRF.reg_file[5], (10 & 20));
                
            if (DUT.IRF.reg_file[6] == (10 | 20))
                $display("PASS: x6 = %0d (OR)", DUT.IRF.reg_file[6]);
            else
                $display("FAIL: x6 = %0d (expected %0d)", DUT.IRF.reg_file[6], (10 | 20));
                
            if (DUT.IRF.reg_file[7] == (10 ^ 20))
                $display("PASS: x7 = %0d (XOR)", DUT.IRF.reg_file[7]);
            else
                $display("FAIL: x7 = %0d (expected %0d)", DUT.IRF.reg_file[7], (10 ^ 20));
                
            if (DUT.IRF.reg_file[8] == 40)
                $display("PASS: x8 = 40 (SLLI)");
            else
                $display("FAIL: x8 = %0d (expected 40)", DUT.IRF.reg_file[8]);
            
            // Test 2: Load/Store
            if (DUT.IRF.reg_file[11] == 10)
                $display("PASS: x11 = 10 (LW)");
            else
                $display("FAIL: x11 = %0d (expected 10)", DUT.IRF.reg_file[11]);
                
            if (DUT.IRF.reg_file[12] == 20)
                $display("PASS: x12 = 20 (LW)");
            else
                $display("FAIL: x12 = %0d (expected 20)", DUT.IRF.reg_file[12]);
                
            if (DUT.IRF.reg_file[13] == 30)
                $display("PASS: x13 = 30 (ADD after LW)");
            else
                $display("FAIL: x13 = %0d (expected 30)", DUT.IRF.reg_file[13]);
            
            // Test 3: Branch
            if (DUT.IRF.reg_file[16] == 0 && DUT.IRF.reg_file[17] == 0 && DUT.IRF.reg_file[18] == 3)
                $display("PASS: Branch (BEQ) executed correctly");
            else
                $display("FAIL: Branch test failed: x16=%0d, x17=%0d, x18=%0d", 
                        DUT.IRF.reg_file[16], DUT.IRF.reg_file[17], DUT.IRF.reg_file[18]);
            
            // Test 4: Jump
            if (DUT.IRF.reg_file[24] == 8 && DUT.IRF.reg_file[26] == 9)
                $display("PASS: Jump (JAL/JALR) executed correctly");
            else
                $display("FAIL: Jump test failed: x24=%0d, x26=%0d", 
                        DUT.IRF.reg_file[24], DUT.IRF.reg_file[26]);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        clk = 0;
        rst = 0;
        eirq = 0;
        tirq = 0;
        sirq = 0;
        rc = 64'h00000000;
        instr_hready = 1;
        data_hready = 1;
        hresp = 0;
        
        $display("\n========================================");
        $display("MSRV32 RV32I Processor Testbench Started");
        $display("========================================\n");
        
        // Load test program
        load_test_program();
        
        // Reset processor
        reset_processor();
        $display("Processor reset completed at time %0t", $time);
        
        // Run for some cycles
        $display("\nExecuting test program...\n");
        
        // Monitor execution for 300 clock cycles
        repeat (300) begin
            @(posedge clk);
            
            // Handle instruction fetch
            instr_out = instr_mem[imaddr[31:2]];
            
            // Handle data memory access
            if (dmwr_req) begin
                // Write to data memory with mask
                if (dmwr_mask[0]) data_mem[dmaddr[31:2]][7:0]   = dmdata[7:0];
                if (dmwr_mask[1]) data_mem[dmaddr[31:2]][15:8]  = dmdata[15:8];
                if (dmwr_mask[2]) data_mem[dmaddr[31:2]][23:16] = dmdata[23:16];
                if (dmwr_mask[3]) data_mem[dmaddr[31:2]][31:24] = dmdata[31:24];
                $display("Time %0t: STORE to addr 0x%h, data=0x%h, mask=%b", 
                        $time, dmaddr, dmdata, dmwr_mask);
            end
            
            // Handle data read
            data_read_out = data_mem[dmaddr[31:2]];
        end
        
        // Display results
        display_registers();
        display_memory();
        check_results();
        
        $display("\n========================================");
        $display("Testbench Completed at time %0t", $time);
        $display("========================================\n");
        
        $finish;
    end
    
    // Monitor PC and instruction
    always @(posedge clk) begin
        if (!rst) begin
            $display("Time %0t: PC=0x%h, Instr=0x%h, ALU_result=0x%h, Branch=%b, Trap=%b", 
                    $time, pc, instruction, alu_result, branch_taken, trap_taken);
        end
    end

endmodule
