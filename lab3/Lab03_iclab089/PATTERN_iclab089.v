/**************************************************************************/
// Copyright (c) 2024, OASIS Lab
// MODULE: PATTERN
// FILE NAME: PATTERN.v
// VERSRION: 1.0
// DATE: August 15, 2024
// AUTHOR: Yu-Hsuan Hsu, NYCU IEE
// DESCRIPTION: ICLAB2024FALL / LAB3 / PATTERN
// MODIFICATION HISTORY:
// Date                 Description
// 
/**************************************************************************/

`ifdef RTL
    `define CYCLE_TIME 7.5
`endif
`ifdef GATE
    `define CYCLE_TIME 7.5
`endif

module PATTERN(
	// OUTPUT
	output reg rst_n,
	output reg clk,
	output reg in_valid,
	output reg [2:0] tetrominoes,
	output reg [2:0] position,
	
	// INPUT
	input tetris_valid,
	input score_valid,
	input fail,
	input [3:0] score,
	input [71:0] tetris
);

//---------------------------------------------------------------------
//   PARAMETER & INTEGER DECLARATION
//---------------------------------------------------------------------
integer total_latency, round_latency;
real CYCLE = `CYCLE_TIME;
integer pattern_id;
integer num_patterns;
integer f_in, f_out;
integer a;
integer tetris_line;//tetris line for recording which line to put the tetris
integer out_num;

//---------------------------------------------------------------------
//    WIRE AND REG
//---------------------------------------------------------------------

reg golden_fail;
reg [3:0] golden_score;
reg [5:0] golden_tetris [0:14];
reg [2:0] golden_tetrominoes, golden_position;
reg after_reset;



//---------------------------------------------------------------------
//   CLOCK GENERATION
//---------------------------------------------------------------------
always #(CYCLE/2.0) clk = ~clk;

//---------------------------------------------------------------------
//    CHECKING
//---------------------------------------------------------------------
always @(negedge clk) begin
    if(after_reset) begin
        if(tetris_valid === 1'b0) begin
            if(tetris !== 72'd0) begin
                $display("************************************************************");  
                $display("                    SPEC-5 FAIL                   ");
                $display("*         tetris should be 0 when tetris valid is low      *");
                $display("************************************************************");
                $finish;
            end
        end

        if(score_valid === 1'b0) begin
            if(score !== 4'd0 || fail !== 1'b0 || tetris_valid !== 1'b0) begin
                $display("************************************************************");  
                $display("                    SPEC-5 FAIL                   ");
                $display("*     Output signals should be 0 when score_valid is low  *");
                $display("************************************************************");
                $finish;
            end
        end
    end
end

//---------------------------------------------------------------------
//   INITIAL BLOCK
//---------------------------------------------------------------------
initial begin
    f_in  = $fopen("../00_TESTBED/input.txt", "r");
    // f_in  = $fopen("../00_TESTBED/input_v2.txt", "r");
    if (f_in == 0) begin
        $display("Failed to open input.txt");
        $finish;
    end
    a = $fscanf(f_in, "%d", num_patterns);//get rid of the space

    //reset all signals
    after_reset = 0;// for avoiding spec5 blocking spec4
    reset_task;
    after_reset = 1; 
    @(negedge clk);

    // Apply patterns
    for (integer i = 0; i < num_patterns; i = i + 1) begin
        golden_fail = 0;
        a = $fscanf(f_in, "%d", golden_tetrominoes);//get rid of the index of input

        for(integer i=0; i<15; i++)
            golden_tetris[i] = 0;
        golden_score = 0;
        golden_fail = 0;
        round_latency = 0;

        for(integer j=0; j<16; j=j+1) begin
            if(golden_fail) begin
                a = $fscanf(f_in, "%d %d", golden_tetrominoes, golden_position);//get rid of the index of input
                //$display("skip");
                continue;
            end
            else begin
                input_task;
                line_clear_task;
                //check if overflow after clean
                for(integer i=14; i>=12; i-=1) begin
                    if(golden_tetris[i] !== {6'b000000}) begin
                        golden_fail = 1;
                        break;
                    end
                end

                if(!golden_fail) begin
                    if(j != 15) begin
                        wait_score_task;
                        check_score_task;
                        repeat($random%4) @(negedge clk);
                    end
                end
            end
        end
        wait_both_task;
        check_both_task;
        $display("\033[0;34mPASS PATTERN NO.%4d,\033[m \033[0;32mExecution Cycle: %3d, \033[0;33m", i, round_latency);
        repeat($random%4) @(negedge clk);
    end
    pass_task;
    
    // End simulation
    $finish;
end

/* Check for SPEC-4*/

//---------------------------------------------------------------------
//   TASK AREA
//---------------------------------------------------------------------

task reset_task; begin
    rst_n = 1'b1;
    in_valid = 1'b0;
    tetrominoes = 3'b000;
    position = 3'b000;
    total_latency = 0;
    for(integer i=0; i<15; i++)
        golden_tetris[i] = 0;
    golden_score = 0;

    force clk = 0;

    // Apply reset
    #CYCLE; rst_n = 1'b0; 
    #CYCLE; rst_n = 1'b1;

    
    // Check initial conditions
    if (score_valid !== 1'b0 || score !== 4'b0 || tetris !== 72'b0 || fail !== 1'b0 || tetris_valid !== 1'b0) begin
        $display("************************************************************");  
        $display("                    SPEC-4 FAIL                   ");
        $display("*  Output signals should be 0 after initial RESET at %8t *", $time);
        $display("************************************************************");
        repeat (2) #CYCLE;
        $finish;
    end
    #CYCLE; release clk;

end endtask



//---------------------------------------------------------------------
//   TASK: Load Input Patterns
//---------------------------------------------------------------------
task input_task; begin
    a = $fscanf(f_in, "%d %d", golden_tetrominoes, golden_position);
    //$display("%d %d", golden_tetrominoes, golden_position);
    in_valid = 1;
    tetrominoes = golden_tetrominoes;
    position = golden_position;

    golden_fail = 0;

    for(integer j=11; j>=0; j=j-1) begin
        case(golden_tetrominoes)
            // O-shape (3'd0): 2x2 block
            3'd0: begin
                if(j>0 && golden_tetris[j][golden_position] === 0 && 
                   golden_tetris[j][golden_position+1] === 0 && 
                   golden_tetris[j+1][golden_position] === 0 && 
                   golden_tetris[j+1][golden_position+1] === 0)
                    golden_fail = 0;
                else if(j==0 && golden_tetris[j][golden_position] === 0 && 
                   golden_tetris[j][golden_position+1] === 0 && 
                   golden_tetris[j+1][golden_position] === 0 && 
                   golden_tetris[j+1][golden_position+1] === 0)
                    tetris_line = j;
                else begin
                    tetris_line = j+1;
                    break;
                end
            end

            // I-shape (3'd1): 4 blocks in a row horizontally
            3'd1: begin
                if(j>0 && golden_tetris[j][golden_position] === 0 && 
                   golden_tetris[j+1][golden_position] === 0 && 
                   golden_tetris[j+2][golden_position] === 0 && 
                   golden_tetris[j+3][golden_position] === 0)
                   golden_fail = 0;
                else if(j==0 && golden_tetris[j][golden_position] === 0 && 
                   golden_tetris[j+1][golden_position] === 0 && 
                   golden_tetris[j+2][golden_position] === 0 && 
                   golden_tetris[j+3][golden_position] === 0)
                    tetris_line = j;
                else begin
                    tetris_line = j+1;
                    break;
                end
            end

            // L-shape (3'd2): 3 blocks in a row with one block down
            3'd2: begin
                if(j>0 && ~golden_tetris[j][golden_position] && 
                   ~golden_tetris[j][golden_position+1] && 
                   ~golden_tetris[j][golden_position+2] && 
                   ~golden_tetris[j][golden_position+3])
                    golden_fail = 0;
                else if(j==0 && ~golden_tetris[j][golden_position] && 
                   ~golden_tetris[j][golden_position+1] && 
                   ~golden_tetris[j][golden_position+2] && 
                   ~golden_tetris[j][golden_position+3])
                    tetris_line = j;
                else begin
                    tetris_line = j+1;
                    break;
                end
            end

            // J-shape (3'd3): 3 blocks in a row with one block down (opposite L-shape)
            3'd3: begin
                if(j>0 && 
                   ~golden_tetris[j+2][golden_position] && 
                   ~golden_tetris[j][golden_position+1] && 
                   ~golden_tetris[j+1][golden_position+1] && 
                   ~golden_tetris[j+2][golden_position+1])
                    golden_fail = 0;
                else if(j==0 && 
                   ~golden_tetris[j+2][golden_position] && 
                   ~golden_tetris[j][golden_position+1] && 
                   ~golden_tetris[j+1][golden_position+1] && 
                   ~golden_tetris[j+2][golden_position+1])
                    tetris_line = j;
                else begin
                    tetris_line = j+1;
                    break;
                end
            end

            // S-shape (3'd4): Z-pattern shape that shifts right
            3'd4: begin
                if(j>0 &&
                   ~golden_tetris[j+1][golden_position] && 
                   ~golden_tetris[j][golden_position] && 
                   ~golden_tetris[j+1][golden_position+1] && 
                   ~golden_tetris[j+1][golden_position+2])
                    golden_fail = 0;
                else if(j==0 &&
                   ~golden_tetris[j+1][golden_position] && 
                   ~golden_tetris[j][golden_position] && 
                   ~golden_tetris[j+1][golden_position+1] && 
                   ~golden_tetris[j+1][golden_position+2])
                    tetris_line = j;
                else begin
                    tetris_line = j+1;
                    break;
                end
            end

            // Z-shape (3'd5): Z-pattern shape that shifts left
            3'd5: begin
                if(j>0 &&
                   ~golden_tetris[j][golden_position] && 
                   ~golden_tetris[j][golden_position+1] && 
                   ~golden_tetris[j+1][golden_position] && 
                   ~golden_tetris[j+2][golden_position])
                    golden_fail = 0;
                else if(j==0 &&
                   ~golden_tetris[j][golden_position] && 
                   ~golden_tetris[j][golden_position+1] && 
                   ~golden_tetris[j+1][golden_position] && 
                   ~golden_tetris[j+2][golden_position])
                    tetris_line = j;
                else begin
                    tetris_line = j+1;
                    break;
                end
            end

            // T-shape (3'd6): A T-pattern shape
            3'd6: begin
                if(j>0 &&
                   ~golden_tetris[j][golden_position+1] && 
                   ~golden_tetris[j+1][golden_position+1] && 
                   ~golden_tetris[j+1][golden_position] && 
                   ~golden_tetris[j+2][golden_position])
                    golden_fail = 0;
                else if(j==0 &&
                   ~golden_tetris[j][golden_position+1] && 
                   ~golden_tetris[j+1][golden_position+1] && 
                   ~golden_tetris[j+1][golden_position] && 
                   ~golden_tetris[j+2][golden_position])
                    tetris_line = j;
                else begin
                    tetris_line = j+1;
                    break;
                end
            end
            3'd7: begin
                if(j>0 &&
                   ~golden_tetris[j][golden_position] && 
                   ~golden_tetris[j][golden_position+1] && 
                   ~golden_tetris[j+1][golden_position+1] && 
                   ~golden_tetris[j+1][golden_position+2])
                    golden_fail = 0;
                else if(j==0 &&
                   ~golden_tetris[j][golden_position] && 
                   ~golden_tetris[j][golden_position+1] && 
                   ~golden_tetris[j+1][golden_position+1] && 
                   ~golden_tetris[j+1][golden_position+2])
                    tetris_line = j;
                else begin
                    tetris_line = j+1;
                    break;
                end
            end
            default: begin
                golden_tetris = golden_tetris;
            end
        endcase
    end


    if(!golden_fail) begin
        case(golden_tetrominoes)
            3'd0: begin
                golden_tetris[tetris_line][golden_position] = 1;
                golden_tetris[tetris_line][golden_position+1] = 1;
                golden_tetris[tetris_line+1][golden_position] = 1;
                golden_tetris[tetris_line+1][golden_position+1] = 1;
            end
            3'd1: begin
                golden_tetris[tetris_line][golden_position] = 1;
                golden_tetris[tetris_line+1][golden_position] = 1;
                golden_tetris[tetris_line+2][golden_position] = 1;
                golden_tetris[tetris_line+3][golden_position] = 1;
            end
            3'd2: begin
                golden_tetris[tetris_line][golden_position] = 1;
                golden_tetris[tetris_line][golden_position+1] = 1;
                golden_tetris[tetris_line][golden_position+2] = 1;
                golden_tetris[tetris_line][golden_position+3] = 1;
            end
            3'd3: begin
                golden_tetris[tetris_line][golden_position+1] = 1;
                golden_tetris[tetris_line+1][golden_position+1] = 1;
                golden_tetris[tetris_line+2][golden_position+1] = 1;
                golden_tetris[tetris_line+2][golden_position] = 1;
            end
            3'd4: begin
                golden_tetris[tetris_line][golden_position] = 1;
                golden_tetris[tetris_line+1][golden_position] = 1;
                golden_tetris[tetris_line+1][golden_position+1] = 1;
                golden_tetris[tetris_line+1][golden_position+2] = 1;
            end
            3'd5: begin
                golden_tetris[tetris_line][golden_position] = 1;
                golden_tetris[tetris_line][golden_position+1] = 1;
                golden_tetris[tetris_line+1][golden_position] = 1;
                golden_tetris[tetris_line+2][golden_position] = 1;
            end
            3'd6: begin
                golden_tetris[tetris_line][golden_position+1] = 1;
                golden_tetris[tetris_line+1][golden_position+1] = 1;
                golden_tetris[tetris_line+1][golden_position] = 1;
                golden_tetris[tetris_line+2][golden_position] = 1;
            end
            3'd7: begin
                golden_tetris[tetris_line][golden_position] = 1;
                golden_tetris[tetris_line][golden_position+1] = 1;
                golden_tetris[tetris_line+1][golden_position+1] = 1;
                golden_tetris[tetris_line+1][golden_position+2] = 1;
            end
            default: golden_tetris = golden_tetris;
        endcase
        //$display("line %d", tetris_line);
        //for(integer i=11; i>=0; i=i-1) begin
        //    $display("%d %d %d %d %d %d", tetris[6*i+5], tetris[6*i+4], tetris[6*i+3], tetris[6*i+2], tetris[6*i+1], tetris[6*i]);
        //end
    end

    //reset the outputs
    @(negedge clk);
    in_valid = 1'b0;
    tetrominoes = 3'bxxx;
    position = 3'bxxx;

end endtask

//---------------------------------------------------------------------
//   TASK: Wait for Response
//---------------------------------------------------------------------

task wait_both_task; begin
    // Wait until the design responds with score_valid and tetris_valid(it will be at the same time I guess?)
    while(score_valid !== 1 || tetris_valid !== 1) begin
        if(score_valid === 1) begin
            if(fail !== golden_fail) begin
                $display("************************************************************");  
                $display("                    SPEC-7 FAIL                   ");
                $display("                    fail not correct!                   ");
                $display("************************************************************");
                repeat (9) @(negedge clk);
                $finish;
            end
        end
        total_latency = total_latency + 1;
        round_latency = round_latency + 1;
        if(round_latency > 1000) begin
            $display("********************************************************");     
            $display("                    SPEC-6 FAIL                   ");
            $display("*  The execution latency exceeded 1000 cycles at %8t   *", $time);
            $display("********************************************************");
            repeat (2) @(negedge clk);
            $finish;
        end
        @(negedge clk);
    end
end endtask

task wait_score_task; begin
    // Wait until the design responds with score_valid and tetris_valid(it will be at the same time I guess?)
    while(score_valid !== 1) begin
        total_latency = total_latency + 1;
        round_latency = round_latency + 1;
        if(round_latency > 1000) begin
            $display("********************************************************");     
            $display("                    SPEC-6 FAIL                   ");
            $display("*  The execution latency exceeded 1000 cycles at %8t   *", $time);
            $display("********************************************************");
            repeat (2) @(negedge clk);
            $finish;
        end
        @(negedge clk);
    end
end endtask

task line_clear_task; begin

    for(integer i=11; i>=0; i=i-1) begin
        if(golden_tetris[i] === {6'b111111}) begin
            //$display("before");
            //for(integer i=11; i>=0; i=i-1) begin
            //    $display("%d %d %d %d %d %d", golden_tetris[i][0], golden_tetris[i][1], golden_tetris[i][2], golden_tetris[i][3], golden_tetris[i][4], golden_tetris[i][5]);
            //end
            //$display("clear %d", i);
            golden_score += 1;
            //only to j=10, because the 11th line will be 0
            for(integer j=i; j<14; j=j+1) begin
                golden_tetris[j] = golden_tetris[j+1];
            end
            //$display("after");
            //for(integer i=11; i>=0; i=i-1) begin
            //    $display("%d %d %d %d %d %d", golden_tetris[i][0], golden_tetris[i][1], golden_tetris[i][2], golden_tetris[i][3], golden_tetris[i][4], golden_tetris[i][5]);
            //end
            golden_tetris[14] = {6'b000000};
        end
    end

end endtask

task check_both_task; begin
    // Wait until the design responds with score_valid and tetris_valid(it will be at the same time I guess?)
    out_num = 0;

    //out_num = 0 then can compair, but if valid > 1 cycle, don't compair anyway
    while(tetris_valid === 1 || score_valid === 1) begin
        if((tetris !== {golden_tetris[11][5:0], golden_tetris[10][5:0], golden_tetris[9][5:0], golden_tetris[8][5:0], golden_tetris[7][5:0], golden_tetris[6][5:0], golden_tetris[5][5:0], golden_tetris[4][5:0], golden_tetris[3][5:0], golden_tetris[2][5:0], golden_tetris[1][5:0], golden_tetris[0][5:0]} ||
            score !== golden_score || fail !== golden_fail) && out_num === 0) begin
            $display("************************************************************");  
            $display("                    SPEC-7 FAIL                   ");
            $display("                    tetris not correct!                   ");
            $display("************************************************************");
            repeat (9) @(negedge clk);
            $finish;
        end
        else begin
            @(negedge clk);
            round_latency = round_latency + 1;
            total_latency = total_latency + 1;
            out_num = out_num + 1;
        end

    end
    if(out_num !== 1) begin
        $display("************************************************************");  
        $display("                    SPEC-8 FAIL                   ");
        $display(" Expected one valid output, but found %d", out_num);
        $display("************************************************************");
        repeat(9) @(negedge clk);
        $finish;
    end

end endtask

task check_score_task; begin
    // Wait until the design responds with score_valid and tetris_valid(it will be at the same time I guess?)
    out_num = 0;

    while(score_valid === 1) begin
        if((score !== golden_score || fail !== golden_fail)&& out_num === 0) begin
            $display("************************************************************");  
            $display("                    SPEC-7 FAIL                   ");
            $display(" Expected: Score = %d                                     ", golden_score);
            $display(" Received: Score = %d                                     ", score);
            $display("************************************************************");
            repeat (9) @(negedge clk);
            $finish;
        end
        else begin
            @(negedge clk);
            round_latency = round_latency + 1;
            total_latency = total_latency + 1;
            out_num = out_num + 1;
        end
    end

    if(out_num !== 1) begin
        $display("************************************************************");  
        $display("                    SPEC-8 FAIL                   ");
        $display(" Expected one valid output, but found %d", out_num);
        $display("************************************************************");
        repeat(9) @(negedge clk);
        $finish;
    end



end endtask

task pass_task; begin
    $display("                  Congratulations!               ");
    $display("              execution cycles = %7d", total_latency);
    $display("              clock period = %4fns", CYCLE);

end endtask

endmodule
// for spec check
// $display("                    SPEC-4 FAIL                   ");
// $display("                    SPEC-5 FAIL                   ");
// $display("                    SPEC-6 FAIL                   ");
// $display("                    SPEC-7 FAIL                   ");
// $display("                    SPEC-8 FAIL                   ");
// for successful design
// $display("                  Congratulations!               ");
// $display("              execution cycles = %7d", total_latency);
// $display("              clock period = %4fns", CYCLE);