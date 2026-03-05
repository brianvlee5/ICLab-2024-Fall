//############################################################################
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//   (C) Copyright Laboratory System Integration and Silicon Implementation
//   All Right Reserved
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//
//   ICLAB 2023 Fall
//   Lab04 Exercise		: Convolution Neural Network 
//   Author     		: Yu-Chi Lin (a6121461214.st12@nycu.edu.tw)
//
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//
//   File Name   : CNN.v
//   Module Name : CNN
//   Release version : V1.0 (Release Date: 2024-10)
//
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//############################################################################

`define CYCLE_TIME      50.0
`define SEED_NUMBER     28825252
`define PATTERN_NUMBER 10000

module PATTERN(
    //Output Port
    clk,
    rst_n,
    in_valid,
    Img,
    Kernel_ch1,
    Kernel_ch2,
	Weight,
    Opt,
    //Input Port
    out_valid,
    out
    );

//---------------------------------------------------------------------
//   PORT DECLARATION          
//---------------------------------------------------------------------
output  logic        clk, rst_n, in_valid;
output  logic[31:0]  Img;
output  logic[31:0]  Kernel_ch1;
output  logic[31:0]  Kernel_ch2;
output  logic[31:0]  Weight;
output  logic        Opt;
input           out_valid;
input   [31:0]  out;

//---------------------------------------------------------------------
//   PARAMETER & INTEGER DECLARATION
//---------------------------------------------------------------------
real CYCLE = `CYCLE_TIME;
parameter inst_sig_width = 23;
parameter inst_exp_width = 8;
parameter inst_ieee_compliance = 0;
parameter inst_arch_type = 0;
parameter inst_arch = 0;
parameter PATTERN_NUMBER = 1000;

integer a;
integer patcount;
integer img_file, kernel1_file, kernel2_file, opt_file, weight_file, ans_file;
integer total_latency, round_latency;

real out_real, golden_out_real; 
real diff;

//---------------------------------------------------------------------
//   Reg & Wires
//---------------------------------------------------------------------

reg [31:0] golden_out;

//================================================================
// clock
//================================================================

always #(CYCLE/2.0) clk = ~clk;
initial	clk = 0;

//---------------------------------------------------------------------
//   Pattern_Design
//---------------------------------------------------------------------

always @(negedge clk) begin
    if(out_valid === 0) begin 
        if(out !== 0) begin
            $display("**************************************************************");
            $display("*                        FAIL!!                              *");
            $display("*   Output signal should be 0 when out_valid is low          *");
            $display("**************************************************************");
            $finish;
        end
    end
end

//---------------------------------------------------------------------
//    Initial
//---------------------------------------------------------------------
initial begin

    img_file  = $fopen("../00_TESTBED/testcase3/Img_3.txt", "r");
    kernel1_file  = $fopen("../00_TESTBED/testcase3/Kernel_ch1_3.txt", "r");
    kernel2_file  = $fopen("../00_TESTBED/testcase3/Kernel_ch2_3.txt", "r");
    opt_file  = $fopen("../00_TESTBED/testcase3/Opt_3.txt", "r");
    weight_file  = $fopen("../00_TESTBED/testcase3/Weight_3.txt", "r");
    ans_file  = $fopen("../00_TESTBED/testcase3/Out_3.txt", "r");
    // f_in  = $fopen("../00_TESTBED/input_v2.txt", "r");
    if (img_file == 0) begin
        $display("Failed to open Img.txt");
        $finish;
    end
    if (kernel1_file == 0) begin
        $display("Failed to open Kernel_ch1.txt");
        $finish;
    end
    if (kernel2_file == 0) begin
        $display("Failed to open Kernel_ch2.txt");
        $finish;
    end
    if (opt_file == 0) begin
        $display("Failed to open Opt.txt");
        $finish;
    end
    if (weight_file == 0) begin
        $display("Failed to open Weight.txt");
        $finish;
    end
    if (ans_file == 0) begin
        $display("Failed to open Out.txt");
        $finish;
    end

	rst_n = 1'b1;
	in_valid = 1'b0;
    total_latency = 0;
	
	force clk = 0;
    #(3);		release clk;

    
	reset_signal_task;

	for(patcount=1; patcount<=PATTERN_NUMBER; patcount=patcount+1) begin
        round_latency = 0;
		input_data_task;
		wait_outvalid_task;
		check_ans_task;
	    $display("\033[0;34mPASS PATTERN NO.%4d,\033[m \033[0;32mexecution cycle : %3d\033[m",patcount ,round_latency);
	end

    pass_task;
end


task reset_signal_task; begin
  #(0.5);	rst_n=0;
  #(CYCLE/2);
  if((out_valid !== 0)||(out !== 0)) 
  begin
    $display("**************************************************************");
    $display("*                        FAIL!!                              *");
    $display("*   Output signal should be 0 after initial RESET at %4t     *",$time);
    $display("**************************************************************");
    $finish;
  end
  #(10);	rst_n=1;
  #(3);		release clk;
end endtask

task input_data_task; begin
	repeat(2)@(negedge clk);
    //dumping index
    a = $fscanf(opt_file, "%d", Opt); 
    a = $fscanf(img_file, "%d", Img);
    a = $fscanf(kernel1_file, "%d", Kernel_ch1);
    a = $fscanf(kernel2_file, "%d", Kernel_ch2);
    a = $fscanf(weight_file, "%d", Weight);

	in_valid = 1'b1;
    for(integer i=0; i<75; i+=1) begin
        if(i == 0) begin
            a = $fscanf(opt_file, "%d", Opt); 
            a = $fscanf(img_file, "%h", Img);
            a = $fscanf(kernel1_file, "%h", Kernel_ch1);
            a = $fscanf(kernel2_file, "%h", Kernel_ch2);
            a = $fscanf(weight_file, "%h", Weight);
        end
        else if(i >= 1 && i< 12) begin
            Opt = 1'bx;
            a = $fscanf(img_file, "%h", Img);
            a = $fscanf(kernel1_file, "%h", Kernel_ch1);
            a = $fscanf(kernel2_file, "%h", Kernel_ch2);
            a = $fscanf(weight_file, "%h", Weight);
        end
        else if(i >= 12 && i < 24) begin
            Opt = 1'bx;
            Kernel_ch1 = 32'bx;
            Kernel_ch2 = 32'bx;
            a = $fscanf(weight_file, "%h", Weight);
            a = $fscanf(img_file, "%h", Img);
        end
        else if(i >= 24 && i < 75) begin
            Opt = 1'bx;
            Kernel_ch1 = 32'bx;
            Kernel_ch2 = 32'bx;
            Weight = 32'bx;
            a = $fscanf(img_file, "%h", Img);
        end
        else begin
            Opt = 1'bx;
            Kernel_ch1 = 32'bx;
            Kernel_ch2 = 32'bx;
            Weight = 32'bx;
            Img = 32'bx;
        end
        @(negedge clk);
    end
	
	in_valid = 1'b0;
    Opt = 1'bx;
    Kernel_ch1 = 32'bx;
    Kernel_ch2 = 32'bx;
    Weight = 32'bx;
    Img = 32'bx;
end endtask

task check_ans_task; begin
    a = $fscanf(ans_file, "%d", golden_out);//dump
    for(integer i=0; i<3; i+=1) begin
        a = $fscanf(ans_file, "%h", golden_out);
        out_real = float32_to_float64(out);
        golden_out_real = float32_to_float64(golden_out);
        diff = (golden_out_real - out_real);

        if(diff >= 0.0001) begin
		    $display ("--------------------------------------------------------------------");
		    $display ("                     PATTERN #%d  FAILED!!!                         ",patcount);
		    $display ("                      Ans: %f, Yours: %f                            ",float32_to_float64(golden_out), float32_to_float64(out));		
		    $display ("                           Error: %f                                ", diff);		
		    $display ("--------------------------------------------------------------------");
		    repeat(2) @(negedge clk);		
		    $finish;
        end
        @(negedge clk);
    end
end endtask

task wait_outvalid_task; begin
    @(negedge clk);
    while(out_valid !== 1) begin
        total_latency = total_latency + 1;
        round_latency = round_latency + 1;
        if(round_latency > 200) begin
            $display("********************************************************");     
            $display("*                        FAIL!!                        *");
            $display("*  The execution latency exceeded 200 cycles at %8t   *", $time);
            $display("********************************************************");
            repeat (2) @(negedge clk);
            $finish;
        end
        @(negedge clk);
    end
end endtask

task pass_task; begin
    $display("                  Congratulations!               ");
    $display("              execution cycles = %7d", total_latency);
    $display("              clock period = %4fns", CYCLE);
    $finish;

end endtask

function real float32_to_float64(input [31:0] single); begin
   reg sign;
   reg [7:0] exponent_single;
   reg [22:0] mantissa_single;
   reg [10:0] exponent_double;
   reg [51:0] mantissa_double;
   reg [63:0] double_bits;
   
       // Extract sign, exponent, and mantissa from the single-precision float
       sign = single[31];                // Sign bit
       exponent_single = single[30:23];  // Exponent
       mantissa_single = single[22:0];   // Mantissa
       
       // Handle special cases: NaN, Infinity, Zero, etc.
       if (exponent_single == 8'hFF) begin
           exponent_double = 11'h7FF;  // Set double exponent to all 1s (NaN or Infinity)
           mantissa_double = {mantissa_single, 29'b0};  // Extend mantissa
       end else if (exponent_single == 8'h00) begin
           exponent_double = 11'h000;  // Zero or subnormal
           mantissa_double = {mantissa_single, 29'b0};  // Extend mantissa
       end else begin
           // Normal case: Adjust the exponent by adding the bias difference (1023 - 127 = 896)
           exponent_double = exponent_single + 11'd896;
           // Extend the mantissa by adding 29 zeros at the end
           mantissa_double = {mantissa_single, 29'b0};
       end

       // Combine the sign, exponent, and mantissa to form the 64-bit double-precision number
       double_bits = {sign, exponent_double, mantissa_double};

       // Convert the 64-bit double_bits into a real (double-precision float)
       float32_to_float64 = $bitstoreal(double_bits);

end endfunction

endmodule



