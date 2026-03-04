
//*********************************************************************************************/

module alu_tb();
   
  reg [31:0] a, b;
  reg [3:0] command;
  reg [(4*8)-1:0] string_cmd;
  wire [31:0] result;

  integer m,n,o;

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


// Step 1. Instantiate the design ALU
  msrv32_alu ALU_DUT(.op_1_in(a), .op_2_in(b), .opcode_in(command), .result_out(result)); 
  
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

  initial
  begin
    initialize;
    for (m=0;m<16;m=m+1)
    begin
      for (n=0;n<16;n=n+1)
      begin
        inputs({{32{1'b0}},m},{{32{1'b0}},n});
        for (o=0;o<4;o=o+1)
        begin
          command=o;
          delay;
        end 
      end
    end
  
    inputs(32'd020,32'd010);
    cmd(ADD);
    delay;
    inputs(8'd25,8'd17);
    cmd(ADD);
    delay;
  
    $finish;
  end
  
  initial $monitor("Input a=%b, b=%b, command=%s, Output y=%b",a,b,string_cmd,result);

endmodule


