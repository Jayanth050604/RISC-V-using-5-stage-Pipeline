module csr_file(

    input clk_in,
    input rst_in,

    input wr_en_in,
    input [11:0] csr_addr_in,
    input [2:0] csr_op_in,
    input [4:0] csr_uimm_in,
    input [31:0] csr_data_in,

    output reg [31:0] csr_data_out,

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

    output mie_out,
    output meie_out,
    output mtie_out,
    output msie_out,
    output meip_out,
    output mtip_out,
    output msip_out,

    input [63:0] real_time_in,

    output [31:0] epc_out,
    output [31:0] trap_address_out
);

    // ========================
    // CSR Registers
    // ========================

    reg [31:0] mstatus;
    reg [31:0] mie;
    reg [31:0] mip;
    reg [31:0] mtvec;
    reg [31:0] mepc;
    reg [31:0] mcause;
    reg [63:0] mcycle;
    reg [63:0] minstret;

    // ========================
    // Outputs Mapping
    // ========================

    assign mie_out   = mstatus[3];
    assign meie_out  = mie[11];
    assign mtie_out  = mie[7];
    assign msie_out  = mie[3];

    assign meip_out  = mip[11];
    assign mtip_out  = mip[7];
    assign msip_out  = mip[3];

    assign epc_out = mepc;
    assign trap_address_out = mtvec;

    // ========================
    // CSR Write Logic
    // ========================

    wire [31:0] csr_write_data =
            (csr_op_in == 3'b001) ? csr_data_in :
            (csr_op_in == 3'b010) ? (csr_data_out | csr_data_in) :
            (csr_op_in == 3'b011) ? (csr_data_out & ~csr_data_in) :
            csr_data_out;

    always @(posedge clk_in or posedge rst_in)
    begin
        if (rst_in)
        begin
            mstatus  <= 0;
            mie      <= 0;
            mip      <= 0;
            mtvec    <= 0;
            mepc     <= 0;
            mcause   <= 0;
            mcycle   <= 0;
            minstret <= 0;
        end
        else
        begin

            // Cycle counter
            mcycle <= mcycle + 1;

            if (instret_inc_in)
                minstret <= minstret + 1;

            // Interrupt pending update
            mip[11] <= e_irq_in;
            mip[7]  <= t_irq_in;
            mip[3]  <= s_irq_in;

            // Trap logic
            if (set_epc_in)
                mepc <= pc_in;

            if (set_cause_in)
                mcause <= {i_or_e_in, 27'b0, cause_in};

            if (mie_clear_in)
                mstatus[3] <= 0;

            if (mie_set_in)
                mstatus[3] <= 1;

            // CSR write
            if (wr_en_in)
            begin
                case (csr_addr_in)

                    12'h300: mstatus <= csr_write_data;
                    12'h304: mie     <= csr_write_data;
                    12'h305: mtvec   <= csr_write_data;
                    12'h341: mepc    <= csr_write_data;
                    12'h342: mcause  <= csr_write_data;
                    12'hB00: mcycle  <= {32'b0, csr_write_data};
                    12'hB02: minstret<= {32'b0, csr_write_data};

                endcase
            end
        end
    end

    // ========================
    // CSR Read MUX
    // ========================

    always @(*)
    begin
        case (csr_addr_in)
            12'h300: csr_data_out = mstatus;
            12'h304: csr_data_out = mie;
            12'h305: csr_data_out = mtvec;
            12'h341: csr_data_out = mepc;
            12'h342: csr_data_out = mcause;
            12'h344: csr_data_out = mip;
            12'hB00: csr_data_out = mcycle[31:0];
            12'hB02: csr_data_out = minstret[31:0];
            default: csr_data_out = 32'b0;
        endcase
    end

endmodule
