module msrv32_csr_file(
    input clk_in,
    input rst_in,
    input wr_en_in,
    input [11:0] csr_addr_in,
    input [2:0] csr_op_in,
    input [4:0] csr_uimm_in,
    input [31:0] csr_data_in,
    input [31:0] pc_in,
    input [31:0] iadder_in,
    input e_irq_in,
    input t_irq_in,
    input s_irq_in,
    input i_or_e_in,
    input set_cause_in,
    input [3:0] cause_in,
    input set_epc_in,
    input instret_inc_in,
    input mie_clear_in,
    input mie_set_in,
    input misaligned_exception_in,
    input [63:0] real_time_in,
    output reg [31:0] csr_data_out,
    output reg mie_out,
    output reg [31:0] epc_out,
    output reg [31:0] trap_address_out,
    output reg meie_out,
    output reg mtie_out,
    output reg msie_out,
    output reg meip_out,
    output reg mtip_out,
    output reg msip_out
);

// CSR Register Definitions
reg [31:0] mstatus;     // Machine Status Register
reg [31:0] misa;         // Machine ISA Register
reg [31:0] mie;          // Machine Interrupt Enable Register
reg [31:0] mtvec;        // Machine Trap-Vector Base-Address Register
reg [31:0] mscratch;     // Machine Scratch Register
reg [31:0] mepc;         // Machine Exception Program Counter
reg [31:0] mcause;       // Machine Cause Register
reg [31:0] mtval;        // Machine Trap Value Register
reg [31:0] mip;          // Machine Interrupt Pending Register
reg [63:0] mcycle;       // Machine Cycle Counter
reg [63:0] minstret;     // Machine Instructions Retired Counter
reg [31:0] mcountinhibit; // Machine Counter Inhibit Register

// Internal signals
wire [31:0] mip_read;
wire [31:0] mie_read;
wire [31:0] mstatus_read;
wire [31:0] mcause_read;
wire [31:0] mepc_read;
wire [31:0] mtval_read;
wire [31:0] mtvec_read;
wire [31:0] mscratch_read;
wire [31:0] misa_read;
wire [31:0] mcycle_read_low, mcycle_read_high;
wire [31:0] minstret_read_low, minstret_read_high;
wire [31:0] mcountinhibit_read;

// CSR Address Map
parameter CSR_MSTATUS      = 12'h300;
parameter CSR_MISA         = 12'h301;
parameter CSR_MIE          = 12'h304;
parameter CSR_MTVEC        = 12'h305;
parameter CSR_MCOUNTEREN   = 12'h306;
parameter CSR_MSCRATCH     = 12'h340;
parameter CSR_MEPC         = 12'h341;
parameter CSR_MCAUSE       = 12'h342;
parameter CSR_MTVAL        = 12'h343;
parameter CSR_MIP          = 12'h344;
parameter CSR_MCYCLE       = 12'hB00;
parameter CSR_MINSTRET     = 12'hB02;
parameter CSR_MCYCLEH      = 12'hB80;
parameter CSR_MINSTRETH    = 12'hB82;
parameter CSR_MCOUNTINHIBIT = 12'h320;

// mstatus bit positions
parameter MIE_BIT = 3;
parameter MPIE_BIT = 7;

// Initialize registers on reset
integer i;

always @(posedge clk_in or posedge rst_in) begin
    if (rst_in) begin
        mstatus <= 32'h00001800;  // M-mode, previous interrupt enabled
        misa <= 32'h40000100;      // RV32I Base ISA
        mie <= 32'h00000000;
        mtvec <= 32'h00000000;
        mscratch <= 32'h00000000;
        mepc <= 32'h00000000;
        mcause <= 32'h00000000;
        mtval <= 32'h00000000;
        mip <= 32'h00000000;
        mcycle <= 64'h00000000;
        minstret <= 64'h00000000;
        mcountinhibit <= 32'h00000000;
        
        mie_out <= 1'b1;
        meie_out <= 1'b0;
        mtie_out <= 1'b0;
        msie_out <= 1'b0;
        meip_out <= 1'b0;
        mtip_out <= 1'b0;
        msip_out <= 1'b0;
        epc_out <= 32'h00000000;
        trap_address_out <= 32'h00000000;
    end else begin
        // Update mie_out from mstatus
        mie_out <= mstatus[MIE_BIT];
        
        // Update interrupt enables
        meie_out <= mie[11];  // MEIE bit
        mtie_out <= mie[7];   // MTIE bit
        msie_out <= mie[3];   // MSIE bit
        
        // Update interrupt pending
        meip_out <= mip[11];  // MEIP bit
        mtip_out <= mip[7];   // MTIP bit
        msip_out <= mip[3];   // MSIP bit
        
        // External interrupt requests update mip
        mip[11] <= e_irq_in;  // MEIP
        mip[7] <= t_irq_in;   // MTIP
        mip[3] <= s_irq_in;   // MSIP
        
        // Set EPC when trap taken
        if (set_epc_in) begin
            mepc <= pc_in;
        end
        
        // Set cause when trap taken
        if (set_cause_in) begin
            mcause[31] <= i_or_e_in;  // Interrupt bit
            mcause[3:0] <= cause_in;   // Exception code
        end
        
        // Handle misaligned exception
        if (misaligned_exception_in) begin
            mtval <= iadder_in;  // Store faulting address
        end
        
        // MIE clear (on trap entry)
        if (mie_clear_in) begin
            mstatus[MPIE_BIT] <= mstatus[MIE_BIT];  // Save current MIE to MPIE
            mstatus[MIE_BIT] <= 1'b0;                // Disable interrupts
        end
        
        // MIE set (on mret)
        if (mie_set_in) begin
            mstatus[MIE_BIT] <= mstatus[MPIE_BIT];   // Restore from MPIE
            mstatus[MPIE_BIT] <= 1'b1;                // Set MPIE to 1
        end
        
        // Update counters
        if (!mcountinhibit[0]) begin  // CY bit
            mcycle <= mcycle + 64'h00000001;
        end
        
        if (instret_inc_in && !mcountinhibit[2]) begin  // IR bit
            minstret <= minstret + 64'h00000001;
        end
        
        // Real-time counter update
        // In a real implementation, this would come from external timer
        
        // CSR Write Operations
        if (wr_en_in) begin
            case (csr_addr_in)
                CSR_MSTATUS: begin
                    case (csr_op_in[1:0])
                        2'b01: mstatus <= mstatus | csr_data_in;   // Set
                        2'b10: mstatus <= mstatus & ~csr_data_in;  // Clear
                        default: mstatus <= csr_data_in;           // Write
                    endcase
                end
                
                CSR_MISA: begin
                    case (csr_op_in[1:0])
                        2'b01: misa <= misa | csr_data_in;
                        2'b10: misa <= misa & ~csr_data_in;
                        default: misa <= csr_data_in;
                    endcase
                end
                
                CSR_MIE: begin
                    case (csr_op_in[1:0])
                        2'b01: mie <= mie | csr_data_in;
                        2'b10: mie <= mie & ~csr_data_in;
                        default: mie <= csr_data_in;
                    endcase
                end
                
                CSR_MTVEC: begin
                    case (csr_op_in[1:0])
                        2'b01: mtvec <= mtvec | csr_data_in;
                        2'b10: mtvec <= mtvec & ~csr_data_in;
                        default: mtvec <= csr_data_in;
                    endcase
                    trap_address_out <= {csr_data_in[31:2], 2'b00};  // Base address
                end
                
                CSR_MSCRATCH: begin
                    case (csr_op_in[1:0])
                        2'b01: mscratch <= mscratch | csr_data_in;
                        2'b10: mscratch <= mscratch & ~csr_data_in;
                        default: mscratch <= csr_data_in;
                    endcase
                end
                
                CSR_MEPC: begin
                    case (csr_op_in[1:0])
                        2'b01: mepc <= mepc | csr_data_in;
                        2'b10: mepc <= mepc & ~csr_data_in;
                        default: mepc <= csr_data_in;
                    endcase
                end
                
                CSR_MCAUSE: begin
                    case (csr_op_in[1:0])
                        2'b01: mcause <= mcause | csr_data_in;
                        2'b10: mcause <= mcause & ~csr_data_in;
                        default: mcause <= csr_data_in;
                    endcase
                end
                
                CSR_MTVAL: begin
                    case (csr_op_in[1:0])
                        2'b01: mtval <= mtval | csr_data_in;
                        2'b10: mtval <= mtval & ~csr_data_in;
                        default: mtval <= csr_data_in;
                    endcase
                end
                
                CSR_MIP: begin
                    case (csr_op_in[1:0])
                        2'b01: mip <= mip | csr_data_in;
                        2'b10: mip <= mip & ~csr_data_in;
                        default: mip <= csr_data_in;
                    endcase
                end
                
                CSR_MCOUNTINHIBIT: begin
                    case (csr_op_in[1:0])
                        2'b01: mcountinhibit <= mcountinhibit | csr_data_in;
                        2'b10: mcountinhibit <= mcountinhibit & ~csr_data_in;
                        default: mcountinhibit <= csr_data_in;
                    endcase
                end
                
                CSR_MCYCLE: begin
                    mcycle[31:0] <= csr_data_in;
                end
                
                CSR_MCYCLEH: begin
                    mcycle[63:32] <= csr_data_in;
                end
                
                CSR_MINSTRET: begin
                    minstret[31:0] <= csr_data_in;
                end
                
                CSR_MINSTRETH: begin
                    minstret[63:32] <= csr_data_in;
                end
            endcase
        end
        
        // Update epc_out and trap_address_out
        epc_out <= mepc;
        trap_address_out <= mtvec;
    end
end

// CSR Read Operation
always @(*) begin
    csr_data_out = 32'h00000000;
    
    case (csr_addr_in)
        CSR_MSTATUS:    csr_data_out = mstatus;
        CSR_MISA:       csr_data_out = misa;
        CSR_MIE:        csr_data_out = mie;
        CSR_MTVEC:      csr_data_out = mtvec;
        CSR_MSCRATCH:   csr_data_out = mscratch;
        CSR_MEPC:       csr_data_out = mepc;
        CSR_MCAUSE:     csr_data_out = mcause;
        CSR_MTVAL:      csr_data_out = mtval;
        CSR_MIP:        csr_data_out = mip;
        CSR_MCYCLE:     csr_data_out = mcycle[31:0];
        CSR_MCYCLEH:    csr_data_out = mcycle[63:32];
        CSR_MINSTRET:   csr_data_out = minstret[31:0];
        CSR_MINSTRETH:  csr_data_out = minstret[63:32];
        CSR_MCOUNTINHIBIT: csr_data_out = mcountinhibit;
        default:        csr_data_out = 32'h00000000;
    endcase
end

endmodule
