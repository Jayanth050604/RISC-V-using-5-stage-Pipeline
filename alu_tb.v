
//*********************************************************************************************/

module alu_tb();
   
  reg [31:0] a, b;
  reg [3:0] command;
  reg [(4*8)-1:0] string_cmd;
  wire [31:0] result;

  integer m,n,o;
  integer idx;
  integer i, j, k;
  reg [31:0] pass_count [0:9];
  reg [31:0] fail_count [0:9];
  reg [31:0] total_pass, total_fail;
  reg [3:0] valid_cmds [0:9];
  reg [31:0] test_values [0:3];
  reg [31:0] expected;

  parameter ADD  = 4'b0000,
            SUB  = 4'b1000,
            SRL  = 4'b0101,
			      SRA  = 4'b1101,
			      SLL = 4'b0001,
            SLT  = 4'b0010,
            SLTU  = 4'b0011,
            OR   = 4'b0110,
            AND = 4'b0111,
            XOR  = 4'b0100;

  parameter ADD_IDX = 0,
            SUB_IDX = 1,
            SRL_IDX = 2,
            SRA_IDX = 3,
            SLL_IDX = 4,
            SLT_IDX = 5,
            SLTU_IDX = 6,
            OR_IDX = 7,
            AND_IDX = 8,
            XOR_IDX = 9;

// Step 1. Instantiate the design ALU
  alu ALU_DUT(.op_1_in(a), .op_2_in(b), .opcode_in(command), .result_out(result)); 
  
// Step 2. Write a task named "initialize" to initialize the inputs of DUT

  task initialize;
  begin
  {a,b,command} = 0;
  end
  endtask


// Step 3. Understand the complete test bench and various tasks defined below.
  
  task inputs(input [31:0] j,k);
  begin
    a=j;
    b=k;
  end
  endtask
  
  task cmd (input [3:0] l);
  begin
    command=l;
  end
  endtask

  task delay();
  begin
    #10;
  end
  endtask
 
  always@(command)
  begin
    case (command)
      ADD   :  string_cmd = "ADD";
      SUB   :  string_cmd = "SUB";
      SLL   :  string_cmd = "SLL";
      SRL   :  string_cmd = "SRL";
      AND   :  string_cmd = "AND";
      OR    :  string_cmd = "OR";
      SRA  :  string_cmd = "SRA";
      XOR   :  string_cmd = "XOR";
      SLT   :  string_cmd = "SLT";
      SLTU   :  string_cmd = "SLTU";
//	  default: string_cmd = "AND";
    endcase
  end

  always @* begin
    case(command)
      ADD: idx = ADD_IDX;
      SUB: idx = SUB_IDX;
      SRL: idx = SRL_IDX;
      SRA: idx = SRA_IDX;
      SLL: idx = SLL_IDX;
      SLT: idx = SLT_IDX;
      SLTU: idx = SLTU_IDX;
      OR: idx = OR_IDX;
      AND: idx = AND_IDX;
      XOR: idx = XOR_IDX;
      default: idx = 10;
    endcase
  end

  function [31:0] expected_result;
    input [31:0] a, b;
    input [3:0] cmd;
    begin
      case(cmd)
        ADD: expected_result = a + b;
        SUB: expected_result = a - b;
        SLL: expected_result = a << b[4:0];
        SRL: expected_result = a >> b[4:0];
        SRA: expected_result = $signed(a) >>> $signed({1'b0, b[4:0]});
        AND: expected_result = a & b;
        OR: expected_result = a | b;
        XOR: expected_result = a ^ b;
        SLT: expected_result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;
        SLTU: expected_result = (a < b) ? 32'd1 : 32'd0;
        default: expected_result = 32'd0;
      endcase
    end
  endfunction

  function [(4*8)-1:0] get_string;
    input integer idx;
    begin
      case(idx)
        ADD_IDX: get_string = "ADD";
        SUB_IDX: get_string = "SUB";
        SRL_IDX: get_string = "SRL";
        SRA_IDX: get_string = "SRA";
        SLL_IDX: get_string = "SLL";
        SLT_IDX: get_string = "SLT";
        SLTU_IDX: get_string = "SLTU";
        OR_IDX: get_string = "OR";
        AND_IDX: get_string = "AND";
        XOR_IDX: get_string = "XOR";
        default: get_string = "UNK";
      endcase
    end
  endfunction

  initial
  begin
    valid_cmds[0] = ADD;
    valid_cmds[1] = SUB;
    valid_cmds[2] = SRL;
    valid_cmds[3] = SRA;
    valid_cmds[4] = SLL;
    valid_cmds[5] = SLT;
    valid_cmds[6] = SLTU;
    valid_cmds[7] = OR;
    valid_cmds[8] = AND;
    valid_cmds[9] = XOR;

    test_values[0] = 32'd10;
    test_values[1] = 32'd100;
    test_values[2] = -32'd5;
    test_values[3] = 32'hFFFFFFFF;

    for (i = 0; i < 10; i = i + 1) begin
      pass_count[i] = 0;
      fail_count[i] = 0;
    end

    initialize;

    for (i = 0; i < 10; i = i + 1) begin
      command = valid_cmds[i];
      for (j = 0; j < 4; j = j + 1) begin
        a = test_values[j];
        for (k = 0; k < 4; k = k + 1) begin
          b = test_values[k];
          delay;
          expected = expected_result(a, b, command);
          if (result == expected) begin
            pass_count[idx] = pass_count[idx] + 1;
          end else begin
            fail_count[idx] = fail_count[idx] + 1;
            $display("FAIL: a=%h, b=%h, cmd=%s, expected=%h, got=%h", a, b, string_cmd, expected, result);
          end
        end
      end
    end

    // Report
    total_pass = 0;
    total_fail = 0;
    $display("ALU Test Report:");
    for (i = 0; i < 10; i = i + 1) begin
      $display("%s: passed %d, failed %d", get_string(i), pass_count[i], fail_count[i]);
      total_pass = total_pass + pass_count[i];
      total_fail = total_fail + fail_count[i];
    end
    $display("Total: passed %d, failed %d", total_pass, total_fail);

    $finish;
  end
  
  initial $monitor("Input a=%h, b=%h, command=%s, Output y=%h",a,b,string_cmd,result);

endmodule


