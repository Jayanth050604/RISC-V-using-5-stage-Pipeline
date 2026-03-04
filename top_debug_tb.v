module msrv32_top_debug_tb;

    // Clock and reset
    reg clk;
    reg rst;
    
    // Instruction memory interface
    reg [31:0] instr_mem [0:1023];
    reg [31:0] instr_out;
    reg instr_hready;
    
    // Data memory interface
    reg [31:0] data_mem [0:1023];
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
    
    // Clock generation
    always #5 clk = ~clk;
    
    // Debug signals
    wire [31:0] pc = DUT.pc;
    wire [31:0] instr = DUT.instr_in;
    wire [31:0] rs1 = DUT.rs1;
    wire [31:0] rs2 = DUT.rs2;
    wire [31:0] alu_result = DUT.alu_result;
    wire [31:0] iaddr = DUT.iaddr;
    wire [3:0] alu_op = DUT.alu_opcode;
    wire branch_taken = DUT.branch_taken;
    wire trap_taken = DUT.trap_taken;
    wire rf_wr_en = DUT.rf_wr_en;
    wire [4:0] rd_addr = DUT.rd_addr;
    wire [31:0] wb_data = DUT.wb_mux_out;
    wire [31:0] pc_mux_out = DUT.pc_mux;
    wire [1:0] pc_src = DUT.pc_src;
    wire flush = DUT.flush;
    
    // Instruction fetch with corrected addressing
    always @(posedge clk) begin
        integer word_index;  // Declared outside the if block
        if (!rst) begin
            // imaddr is byte address (0, 4, 8, 12, ...)
            // Convert to word index by shifting right by 2
            word_index = imaddr >> 2;
            
            // Check if word_index is within memory bounds
            if (word_index >= 0 && word_index < 1024) begin
                instr_out = instr_mem[word_index];
                $display("FETCH[%0t]: byte_addr=%h, word_index=%0d, instr=%h", 
                        $time, imaddr, word_index, instr_out);
            end else begin
                instr_out = 32'h00000013;  // NOP if out of range
                $display("FETCH[%0t]: byte_addr=%h out of range (word_index=%0d) - USING NOP", 
                        $time, imaddr, word_index);
            end
        end
    end
    
    // Initialize memory with simple test program
    task load_simple_test;
        integer i;
        begin
            for (i = 0; i < 1024; i = i + 1) begin
                instr_mem[i] = 32'h00000013;  // NOP
                data_mem[i] = 32'h00000000;
            end
            
            // Test program at various addresses
            instr_mem[0] = 32'h02a00093;  // 0x00: addi x1, x0, 42
            instr_mem[1] = 32'h00108093;  // 0x04: addi x1, x1, 1  (x1 = 43)
            instr_mem[2] = 32'h00208133;  // 0x08: add x2, x1, x2   (x2 = x1 + x2)
            
            $display("\n=== Test Program Loaded ===");
            $display("[0] %h: addi x1, x0, 42", instr_mem[0]);
            $display("[1] %h: addi x1, x1, 1", instr_mem[1]);
            $display("[2] %h: add x2, x1, x2", instr_mem[2]);
            $display("Memory range: 0-%0d words", 1023);
        end
    endtask
    
    // Reset task
    task reset_processor;
        begin
            rst = 1;
            #20;
            rst = 0;
            #10;
        end
    endtask
    
    // Main test
    initial begin
        $dumpfile("debug.vcd");
        $dumpvars(0, msrv32_top_debug_tb);
        
        // Initialize
        clk = 0;
        rst = 0;
        eirq = 0;
        tirq = 0;
        sirq = 0;
        rc = 64'h0;
        instr_hready = 1;
        data_hready = 1;
        hresp = 0;
        
        $display("\n========================================");
        $display("DEBUG: MSRV32 RV32I Processor Test");
        $display("========================================\n");
        
        // Load test program
        load_simple_test();
        
        // Reset processor
        reset_processor();
        $display("\n=== Processor Reset Complete ===\n");
        
        // Run for 30 cycles
        repeat (30) begin
            @(posedge clk);
            
            $display("Time=%0t, PC=%h, PC_src=%b, Flush=%b, Instr=%h, rs1=%h, rs2=%h, ALU=%h, WB=%h, rd=%d, wr_en=%b", 
                    $time, pc, pc_src, flush, instr, rs1, rs2, alu_result, wb_data, rd_addr, rf_wr_en);
        end
        
        $display("\n=== Final Register Values ===");
        $display("x1 = %h (expected 42 or 43)", DUT.IRF.reg_file[1]);
        $display("x2 = %h", DUT.IRF.reg_file[2]);
        
        $finish;
    end

endmodule
