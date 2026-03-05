
// `include "../00_TESTBED/pseudo_DRAM.sv"
`include "Usertype.sv"


`define PATTERN_NUMBER 5750



program automatic PATTERN(input clk, INF.PATTERN inf);
import usertype::*;
//================================================================
// parameters & integer
//================================================================
parameter DRAM_p_r = "../00_TESTBED/DRAM/dram.dat";
parameter MAX_CYCLE=1000;
parameter PAT_NUM = `PATTERN_NUMBER;

integer delay;
integer total_latency, latency;
integer pat_count, i, j, input_cnt;
integer update_tmp_a, update_tmp_b, update_tmp_c, update_tmp_d;
integer dram_tmp_a, dram_tmp_b, dram_tmp_c, dram_tmp_d;
integer fout_debug;

//================================================================
// Random classes 
//================================================================
class Rand_formula;
    randc Formula_Type form_type;
    constraint range{
        form_type inside{Formula_A, Formula_B, Formula_C, Formula_D, Formula_E, Formula_F, Formula_G, Formula_H};
    }
endclass

class Rand_act;
    randc Action act;
    constraint range{
        act inside{Index_Check, Update, Check_Valid_Date};
    }
endclass

class Rand_mode;
    randc Mode mode_id;
    constraint range{
        mode_id inside{Insensitive, Normal, Sensitive};
    }
endclass

//================================================================
// wire & registers 
//================================================================
logic [7:0] golden_DRAM [((65536+8*256)-1):(65536+0)];  

Index today_index_a, today_index_b, today_index_c, today_index_d;
Index dram_index_a, dram_index_b, dram_index_c, dram_index_d;
logic signed [11:0] var_index_a, var_index_b, var_index_c, var_index_d;
Index g_a, g_b, g_c, g_d;
Date today_date, dram_date;
Data_No data_no;
Warn_Msg golden_warn;

Rand_act rand_act;
Rand_formula rand_formula;
Rand_mode rand_mode;


logic golden_complete;
logic stop;
logic [20:0] result, threshold;
logic ones [0:3];


//================================================================
//  Initial
//================================================================
initial begin
	fout_debug = $fopen("../00_TESTBED/debug.txt", "w");
    $readmemh(DRAM_p_r, golden_DRAM);
    rand_act = new();
    rand_mode = new();
    rand_formula = new();
    total_latency = 0;
    reset_task;

    for(pat_count = 0; pat_count < PAT_NUM; pat_count += 1) begin
        pattern_input_task;
        cal_ans_task;
        check_ans_task;
    end

    // Pass all the pattern
    YOU_PASS_task;
	$fclose(fout_debug);
	#(10); $finish;

end


//================================================================
// Tasks
//================================================================
//always_comb begin : check_out_valid
//    if ((inf.out_valid && inf.sel_action_valid) || 
//        (inf.out_valid && inf.formula_valid) || 
//        (inf.out_valid && inf.mode_valid) || 
//        (inf.out_valid && inf.date_valid) || 
//        (inf.out_valid && inf.data_no_valid) || 
//        (inf.out_valid && inf.index_valid)) begin
//        fail_task(); // Ensure this task is defined elsewhere
//        $display("************************************************************");  
//        $display("*                         FAIL!                            *");    
//        $display("*    The out_valid signal cannot overlap with in_valid.    *");
//        $display("************************************************************");
//        #(10); // Optional delay for observability
//        $finish; // Stop simulation
//    end
//end


task reset_task; begin
    inf.rst_n = 1'b1;
    inf.sel_action_valid = 1'b0;
    inf.formula_valid = 1'b0;
    inf.mode_valid = 1'b0;
    inf.date_valid = 1'b0;
    inf.data_no_valid = 1'b0;
    inf.index_valid = 1'b0;
    inf.D = 'dx;

    force clk = 0;

    #(10); inf.rst_n = 1'b0;
    #(50); inf.rst_n = 1'b1;

    release clk;

//    if(inf.out_valid !== 1'b0 || inf.warn_msg !== 2'b00 || inf.complete !== 1'b0) begin
//        fail_task;
//		$display ("--------------------------------------------------");
//		$display ("                       FAIL                       ");
//		$display ("        output signal should be 0 after reset     ");
//		$display ("--------------------------------------------------");
//        repeat(2) @(negedge clk);
//        $finish;            
//    end
    
end
endtask

task pattern_input_task; begin
    //===========================================================
    //                   Randomize
    //===========================================================
    //rand_act.randomize();
    if(pat_count >= 0 && pat_count < 3000)
        rand_act.act = Index_Check;
    else if(pat_count >= 3000 && pat_count < 3600)
        rand_act.act = (pat_count % 2) ? Update : Index_Check;
    else if(pat_count >= 3600 && pat_count < 4200)
        rand_act.act = (pat_count % 2) ? Check_Valid_Date : Index_Check;
    else if(pat_count >= 4200 && pat_count < 4800)
        rand_act.act = (pat_count % 2) ? Check_Valid_Date : Update;
    else if(pat_count >= 4800 && pat_count < 5100)
        rand_act.act = Check_Valid_Date;
    else if(pat_count == 5100)
        rand_act.act = Index_Check;
    else if(pat_count >= 5101 && pat_count <= 5402)
        rand_act.act = Update;
    else
        rand_act.randomize();

    if(pat_count >= 0 && pat_count < 450)
        rand_formula.form_type = Formula_A;
    else if(pat_count >= 450 && pat_count < 900)
        rand_formula.form_type = Formula_B;
    else if(pat_count >= 900 && pat_count < 1350)
        rand_formula.form_type = Formula_C;
    else if(pat_count >= 1350 && pat_count < 1800)
        rand_formula.form_type = Formula_D;
    else if(pat_count >= 1800 && pat_count < 2250)
        rand_formula.form_type = Formula_E;
    else if(pat_count >= 2250 && pat_count < 2700)
        rand_formula.form_type = Formula_F;
    else if(pat_count >= 2700 && pat_count < 3300)
        rand_formula.form_type = Formula_G;
    else if(pat_count >= 3300 && pat_count < 4200)
        rand_formula.form_type = Formula_H;
    else
        rand_formula.randomize();

    if(pat_count < 3000 || pat_count >= 3300) begin
        if((pat_count % 450) >= 0 && (pat_count % 450) < 150) begin
            rand_mode.mode_id = Insensitive;
        end
        else if((pat_count % 450) >= 150 && (pat_count % 450) < 300) begin
            rand_mode.mode_id = Normal;
        end
        else
            rand_mode.mode_id = Sensitive;
    end
    else if(pat_count < 3300 && pat_count >= 3000) begin
        rand_mode.mode_id = Sensitive;
    end
    else
        rand_mode.randomize();

    //rand_formula.randomize();
    //rand_mode.randomize();

    data_no = $urandom_range(0, 255);
    dram_index_a = {golden_DRAM[65536 + 7 + 8*(data_no)], golden_DRAM[65536 + 6 + 8*(data_no)][7:4]};
    dram_index_b = {golden_DRAM[65536 + 6 + 8*(data_no)][3:0], golden_DRAM[65536 + 5 + 8*(data_no)]};
    dram_date.M = golden_DRAM[65536 + 4 + 8*(data_no)];
    dram_index_c = {golden_DRAM[65536 + 3 + 8*(data_no)], golden_DRAM[65536 + 2 + 8*(data_no)][7:4]};
    dram_index_d = {golden_DRAM[65536 + 2 + 8*(data_no)][3:0], golden_DRAM[65536 + 1 + 8*(data_no)]};
    dram_date.D = golden_DRAM[65536 + 0 + 8*(data_no)];

    today_date.M = $urandom_range(1, 12);
    case(today_date.M)
        1, 3, 5, 7, 8, 10, 12: begin
            today_date.D = $urandom_range(1, 31);
        end
        4, 6, 9, 11: begin
            today_date.D = $urandom_range(1, 30);
        end
        2: begin
            today_date.D = $urandom_range(1, 28);
        end
        default: begin
            today_date.D = 'dx;
        end
    endcase 
    today_index_a = $urandom_range(0, 4095);
    today_index_b = $urandom_range(0, 4095);
    today_index_c = $urandom_range(0, 4095);
    today_index_d = $urandom_range(0, 4095);
    var_index_a = $random() % 4096;
    var_index_b = $random() % 4096;
    var_index_c = $random() % 4096;
    var_index_d = $random() % 4096;

    //===========================================================
    //                   DRAM
    //===========================================================

    //===========================================================
    //                   Input
    //===========================================================
    //delay = $urandom_range(1, 4);
    delay = 1;
    repeat(delay) @(negedge clk);

    inf.sel_action_valid = 1'b1;

    inf.D = rand_act.act;
    @(negedge clk);

    inf.sel_action_valid = 1'b0;
    inf.D = 'dx;

    //delay = $urandom_range(0, 3);
    delay = 0;
    repeat(delay) @(negedge clk);

    if(rand_act.act == Index_Check) begin
        inf.formula_valid = 1'b1;
        inf.D = rand_formula.form_type;
        @(negedge clk);

        inf.formula_valid = 1'b0;
        inf.D = 'dx;

        //delay = $urandom_range(0, 3);
        delay = 0;
        repeat(delay) @(negedge clk);

        inf.mode_valid = 1'b1;
        inf.D = rand_mode.mode_id;
        @(negedge clk);

        inf.mode_valid = 1'b0;
        inf.D = 'dx;

        //delay = $urandom_range(0, 3);
        delay = 0;
        repeat(delay) @(negedge clk);

        inf.date_valid = 1'b1;
        inf.D = today_date;
        @(negedge clk);

        inf.date_valid = 1'b0;
        inf.D = 'dx;

        //delay = $urandom_range(0, 3);
        delay = 0;
        repeat(delay) @(negedge clk);

        inf.data_no_valid = 1'b1;
        inf.D = data_no;
        @(negedge clk);

        inf.data_no_valid = 1'b0;
        inf.D = 'dx;

        //delay = $urandom_range(0, 3);
        delay = 0;
        repeat(delay) @(negedge clk);

        inf.index_valid = 1'b1;
        inf.D = today_index_a;
        @(negedge clk);

        inf.index_valid = 1'b0;
        inf.D = 'dx;

        //delay = $urandom_range(0, 3);
        delay = 0;
        repeat(delay) @(negedge clk);

        inf.index_valid = 1'b1;
        inf.D = today_index_b;
        @(negedge clk);

        inf.index_valid = 1'b0;
        inf.D = 'dx;

        //delay = $urandom_range(0, 3);
        delay = 0;
        repeat(delay) @(negedge clk);

        inf.index_valid = 1'b1;
        inf.D = today_index_c;
        @(negedge clk);

        inf.index_valid = 1'b0;
        inf.D = 'dx;

        //delay = $urandom_range(0, 3);
        delay = 0;
        repeat(delay) @(negedge clk);

        inf.index_valid = 1'b1;
        inf.D = today_index_d;
        @(negedge clk);

        inf.index_valid = 1'b0;
        inf.D = 'dx;

    end
    else if(rand_act.act == Update) begin
        inf.date_valid = 1'b1;
        inf.D = today_date;
        @(negedge clk);

        inf.date_valid = 1'b0;
        inf.D = 'dx;

        //delay = $urandom_range(0, 3);
        delay = 0;
        repeat(delay) @(negedge clk);

        inf.data_no_valid = 1'b1;
        inf.D = data_no;
        @(negedge clk);

        inf.data_no_valid = 1'b0;
        inf.D = 'dx;

        //delay = $urandom_range(0, 3);
        delay = 0;
        repeat(delay) @(negedge clk);

        inf.index_valid = 1'b1;
        inf.D = var_index_a;
        @(negedge clk);

        inf.index_valid = 1'b0;
        inf.D = 'dx;

        //delay = $urandom_range(0, 3);
        delay = 0;
        repeat(delay) @(negedge clk);

        inf.index_valid = 1'b1;
        inf.D = var_index_b;
        @(negedge clk);

        inf.index_valid = 1'b0;
        inf.D = 'dx;

        //delay = $urandom_range(0, 3);
        delay = 0;
        repeat(delay) @(negedge clk);

        inf.index_valid = 1'b1;
        inf.D = var_index_c;
        @(negedge clk);

        inf.index_valid = 1'b0;
        inf.D = 'dx;

        //delay = $urandom_range(0, 3);
        delay = 0;
        repeat(delay) @(negedge clk);

        inf.index_valid = 1'b1;
        inf.D = var_index_d;
        @(negedge clk);

        inf.index_valid = 1'b0;
        inf.D = 'dx;
    end
    else if(rand_act.act == Check_Valid_Date) begin
        inf.date_valid = 1'b1;
        inf.D = today_date;
        @(negedge clk);

        inf.date_valid = 1'b0;
        inf.D = 'dx;

        //delay = $urandom_range(0, 3);
        delay = 0;
        repeat(delay) @(negedge clk);

        inf.data_no_valid = 1'b1;
        inf.D = data_no;
        @(negedge clk);

        inf.data_no_valid = 1'b0;
        inf.D = 'dx;
    end
end
endtask

task cal_ans_task; begin
    //calculate answer

    g_a = (dram_index_a > today_index_a) ? dram_index_a - today_index_a : today_index_a - dram_index_a;
    g_b = (dram_index_b > today_index_b) ? dram_index_b - today_index_b : today_index_b - dram_index_b;
    g_c = (dram_index_c > today_index_c) ? dram_index_c - today_index_c : today_index_c - dram_index_c;
    g_d = (dram_index_d > today_index_d) ? dram_index_d - today_index_d : today_index_d - dram_index_d;

    golden_warn = No_Warn;

    stop = 1'b0;

    if(rand_act.act == Index_Check) begin
        if(today_date.M < dram_date.M) begin
            golden_warn = Date_Warn;
            stop = 1'b1;
        end
        else if(today_date.M == dram_date.M) begin
            if(today_date.D < dram_date.D) begin
                golden_warn = Date_Warn;
                stop = 1'b1;
            end
        end

        if(!stop) begin
            case(rand_mode.mode_id)
                Insensitive: begin
                    case(rand_formula.form_type)
                        Formula_A: threshold = 2047;
                        Formula_B: threshold = 800;
                        Formula_C: threshold = 2047;
                        Formula_D: threshold = 3;
                        Formula_E: threshold = 3;
                        Formula_F: threshold = 800;
                        Formula_G: threshold = 800;
                        Formula_H: threshold = 800;
                        default: threshold = 'dx;
                    endcase
                end
                Normal: begin
                    case(rand_formula.form_type)
                        Formula_A: threshold = 1023;
                        Formula_B: threshold = 400;
                        Formula_C: threshold = 1023;
                        Formula_D: threshold = 2;
                        Formula_E: threshold = 2;
                        Formula_F: threshold = 400;
                        Formula_G: threshold = 400;
                        Formula_H: threshold = 400;
                        default: threshold = 'dx;
                    endcase
                end
                Sensitive: begin
                    case(rand_formula.form_type)
                        Formula_A: threshold = 511;
                        Formula_B: threshold = 200;
                        Formula_C: threshold = 511;
                        Formula_D: threshold = 1;
                        Formula_E: threshold = 1;
                        Formula_F: threshold = 200;
                        Formula_G: threshold = 200;
                        Formula_H: threshold = 200;
                        default: threshold = 'dx;
                    endcase
                end
                default: threshold = 'dx;
            endcase

            case(rand_formula.form_type)
                Formula_A: begin
                    result = (dram_index_a + dram_index_b + dram_index_c + dram_index_d)/4;
                end
                Formula_B: begin
                    result = Max(dram_index_a, dram_index_b, dram_index_c, dram_index_d) - Min(dram_index_a, dram_index_b, dram_index_c, dram_index_d);
                end
                Formula_C: begin
                    result = Min(dram_index_a, dram_index_b, dram_index_c, dram_index_d);
                end
                Formula_D: begin
                    ones[0] = (dram_index_a >= 'd2047);
                    ones[1] = (dram_index_b >= 'd2047);
                    ones[2] = (dram_index_c >= 'd2047);
                    ones[3] = (dram_index_d >= 'd2047);
                    result = ones[0] + ones[1] + ones[2] + ones[3];
                end
                Formula_E: begin
                    ones[0] = (dram_index_a >= today_index_a);
                    ones[1] = (dram_index_b >= today_index_b);
                    ones[2] = (dram_index_c >= today_index_c);
                    ones[3] = (dram_index_d >= today_index_d);
                    result = ones[0] + ones[1] + ones[2] + ones[3];
                end
                Formula_F: begin
                    result = (g_a + g_b + g_c + g_d) - Max(g_a, g_b, g_c, g_d);
                    result = result / 3;
                end
                Formula_G: begin
                    result = 0;
                    result += Third(g_a, g_b, g_c, g_d) / 4;
                    result += Second(g_a, g_b, g_c, g_d) / 4;
                    result += Min(g_a, g_b, g_c, g_d)/2;
                end
                Formula_H: begin
                    result = (g_a + g_b + g_c + g_d) / 4;
                end
            endcase

            if(result >= threshold)
                golden_warn = Risk_Warn;
        end
        else begin
            result = 'dx;
            threshold = 'dx;
        end

        if(golden_warn == Risk_Warn || golden_warn == Date_Warn)
            golden_complete = 0;
        else
            golden_complete = 1;
    end
    else if(rand_act.act == Update) begin
        dram_tmp_a = dram_index_a;
        dram_tmp_b = dram_index_b;
        dram_tmp_c = dram_index_c;
        dram_tmp_d = dram_index_d;

        update_tmp_a = dram_tmp_a + var_index_a;
        if(update_tmp_a > 4095) begin
            update_tmp_a = 4095;
            golden_warn = Data_Warn;
        end
        else if(update_tmp_a < 0) begin
            update_tmp_a = 0;
            golden_warn = Data_Warn;
        end
        {golden_DRAM[65536 + 7 + 8*(data_no)], golden_DRAM[65536 + 6 + 8*(data_no)][7:4]} = update_tmp_a;

        update_tmp_b = dram_tmp_b + var_index_b;
        if(update_tmp_b > 4095) begin
            update_tmp_b = 4095;
            golden_warn = Data_Warn;
        end
        else if(update_tmp_b < 0) begin
            update_tmp_b = 0;
            golden_warn = Data_Warn;
        end
        {golden_DRAM[65536 + 6 + 8*(data_no)][3:0], golden_DRAM[65536 + 5 + 8*(data_no)]} = update_tmp_b;

        update_tmp_c = dram_tmp_c + var_index_c;
        if(update_tmp_c > 4095) begin
            update_tmp_c = 4095;
            golden_warn = Data_Warn;
        end
        else if(update_tmp_c < 0) begin
            update_tmp_c = 0;
            golden_warn = Data_Warn;
        end
        {golden_DRAM[65536 + 3 + 8*(data_no)], golden_DRAM[65536 + 2 + 8*(data_no)][7:4]} = update_tmp_c;

        update_tmp_d = dram_tmp_d + var_index_d;
        if(update_tmp_d > 4095) begin
            update_tmp_d = 4095;
            golden_warn = Data_Warn;
        end
        else if(update_tmp_d < 0) begin
            update_tmp_d = 0;
            golden_warn = Data_Warn;
        end
        {golden_DRAM[65536 + 2 + 8*(data_no)][3:0], golden_DRAM[65536 + 1 + 8*(data_no)]} = update_tmp_d;

        golden_DRAM[65536 + 4 + 8*(data_no)] = today_date.M;
        golden_DRAM[65536 + 0 + 8*(data_no)] = today_date.D;

        if(golden_warn == Data_Warn)
            golden_complete = 0;
        else
            golden_complete = 1;
    end
    else if(rand_act.act == Check_Valid_Date) begin
        if(today_date.M < dram_date.M) begin
            golden_warn = Date_Warn;
        end
        else if(today_date.M == dram_date.M) begin
            if(today_date.D < dram_date.D) begin
                golden_warn = Date_Warn;
            end
        end

        if(golden_warn == Date_Warn)
            golden_complete = 0;
        else
            golden_complete = 1;
    end
    debug_output_task;
end
endtask

task check_ans_task; begin
    //start checking answer
    latency = 0;
	while(inf.out_valid !== 1) begin
		latency = latency + 1;
		//if(latency > 1000) begin
		//	fail_task;
		//	$display ("-------------------------------------------------------");
		//	$display ("                         FAIL                          ");
		//	$display ("       excution latency is limited in 1000 cycles      ");
		//	$display ("-------------------------------------------------------");
		//	#(5); $finish;
		//end
		// Wait a cycle
		@(negedge clk);
	end

    if(inf.warn_msg !== golden_warn || inf.complete !== golden_complete) begin
		fail_task;
		$display ("-------------------------------------------------------");
		$display ("                         FAIL                          ");
		$display ("                     Wrong Answer                      ");
		$display ("-------------------------------------------------------");
		$display ("                     PATTERN %5d                       ", pat_count+1);
		$display ("           gold_warn / your_warn : %2d / %2d         ", golden_warn, inf.warn_msg);
		$display ("           gold_comp / your_comp : %2d / %2d       ", golden_complete, inf.complete);
		$display ("-------------------------------------------------------");
		#(5); $finish;
    end

	$display("\033[0;34mPASS PATTERN NO.%5d, \033[m \033[0;32mExecution Cycle: %3d\033[m", pat_count+1, latency);
	total_latency = total_latency + latency;
	latency = 0;

end
endtask

task debug_output_task; begin
	$fwrite(fout_debug, "// ==================== PATTERN %5d ==================== //\n\n", pat_count+1);
    case(rand_act.act)
        Index_Check: begin
            $fwrite(fout_debug, "Mode: Index Check\n\n");
            case(rand_formula.form_type)
                Formula_A: $fwrite(fout_debug, "Formula Type: Formula_A\n\n");
                Formula_B: $fwrite(fout_debug, "Formula Type: Formula_B\n\n");
                Formula_C: $fwrite(fout_debug, "Formula Type: Formula_C\n\n");
                Formula_D: $fwrite(fout_debug, "Formula Type: Formula_D\n\n");
                Formula_E: $fwrite(fout_debug, "Formula Type: Formula_E\n\n");
                Formula_F: $fwrite(fout_debug, "Formula Type: Formula_F\n\n");
                Formula_G: $fwrite(fout_debug, "Formula Type: Formula_G\n\n");
                Formula_H: $fwrite(fout_debug, "Formula Type: Formula_H\n\n");
            endcase
            case(rand_mode.mode_id)
                Insensitive: $fwrite(fout_debug, "Threshold mode: Insensitive\n\n");
                Normal: $fwrite(fout_debug, "Threshold mode: Normal\n\n");
                Sensitive: $fwrite(fout_debug, "Threshold mode: Sensitive\n\n");
            endcase
            $fwrite(fout_debug, "Today's Date: %2d/%2d\n\n", today_date.M, today_date.D);
            $fwrite(fout_debug, "DRAM Data No.%3d / %5h\n\n", data_no, 'h10000+(data_no*8));
            $fwrite(fout_debug, "DRAM's Date: %2d/%2d\n\n", dram_date.M, dram_date.D);
            $fwrite(fout_debug, "I(A), TI(A), G(A): %4d, %4d, %4d\n\n", dram_index_a, today_index_a, g_a);
            $fwrite(fout_debug, "I(B), TI(B), G(B): %4d, %4d, %4d\n\n", dram_index_b, today_index_b, g_b);
            $fwrite(fout_debug, "I(C), TI(C), G(C): %4d, %4d, %4d\n\n", dram_index_c, today_index_c, g_c);
            $fwrite(fout_debug, "I(D), TI(D), G(D): %4d, %4d, %4d\n\n", dram_index_d, today_index_d, g_d);
            $fwrite(fout_debug, "Threshold: %4d\n\n", threshold);
            $fwrite(fout_debug, "Result of Formula: %7d\n\n", result);

            $fwrite(fout_debug, "========================== Output ===========================\n\n");
            case(golden_warn)
                No_Warn: $fwrite(fout_debug, "Golden_warning: No_Warn\n\n");
                Date_Warn: $fwrite(fout_debug, "Golden_warning: Date_Warn\n\n");
                Risk_Warn: $fwrite(fout_debug, "Golden_warning: Risk_Warn\n\n");
                Data_Warn: $fwrite(fout_debug, "Golden_warning: Data_Warn\n\n");
            endcase
            $fwrite(fout_debug, "Golden_complete: %d\n\n", golden_complete);
        end
        Update: begin
            $fwrite(fout_debug, "Mode: Update\n\n");
            $fwrite(fout_debug, "Data Date(for replace): %2d/%2d\n\n", today_date.M, today_date.D);
            $fwrite(fout_debug, "DRAM Data No.%3d / %5h\n\n", data_no, 'h10000+(data_no*8));
            $fwrite(fout_debug, "Original / Variation in I(A): %4d / %5d\n\n", dram_index_a, var_index_a);
            $fwrite(fout_debug, "Original / Variation in I(B): %4d / %5d\n\n", dram_index_b, var_index_b);
            $fwrite(fout_debug, "Original / Variation in I(C): %4d / %5d\n\n", dram_index_c, var_index_c);
            $fwrite(fout_debug, "Original / Variation in I(D): %4d / %5d\n\n", dram_index_d, var_index_d);

            $fwrite(fout_debug, "========================== Output ===========================\n\n");
            $fwrite(fout_debug, "New I(A): %d\n\n", update_tmp_a);
            $fwrite(fout_debug, "New I(B): %d\n\n", update_tmp_b);
            $fwrite(fout_debug, "New I(C): %d\n\n", update_tmp_c);
            $fwrite(fout_debug, "New I(D): %d\n\n", update_tmp_d);
            case(golden_warn)
                No_Warn: $fwrite(fout_debug, "Golden_warning: No_Warn\n\n");
                Date_Warn: $fwrite(fout_debug, "Golden_warning: Date_Warn\n\n");
                Risk_Warn: $fwrite(fout_debug, "Golden_warning: Risk_Warn\n\n");
                Data_Warn: $fwrite(fout_debug, "Golden_warning: Data_Warn\n\n");
            endcase
            $fwrite(fout_debug, "Golden_complete: %d\n\n", golden_complete);

        end
        Check_Valid_Date: begin
            $fwrite(fout_debug, "Mode: Check Valid Date\n\n");
            $fwrite(fout_debug, "Today's Date: %2d/%2d\n\n", today_date.M, today_date.D);
            $fwrite(fout_debug, "DRAM's Date: %2d/%2d\n\n", dram_date.M, dram_date.D);
            $fwrite(fout_debug, "DRAM Data No.%3d / %5h\n\n", data_no, 'h10000+(data_no*8));
            $fwrite(fout_debug, "========================== Output ===========================\n\n");
            case(golden_warn)
                No_Warn: $fwrite(fout_debug, "Golden_warning: No_Warn\n\n");
                Date_Warn: $fwrite(fout_debug, "Golden_warning: Date_Warn\n\n");
                Risk_Warn: $fwrite(fout_debug, "Golden_warning: Risk_Warn\n\n");
                Data_Warn: $fwrite(fout_debug, "Golden_warning: Data_Warn\n\n");
            endcase
            $fwrite(fout_debug, "Golden_complete: %d\n\n", golden_complete);
        end
    endcase
end
endtask

task YOU_PASS_task; begin
$display("\033[37m                                                                                                                                          ");        
$display("\033[37m                                                                                \033[32m      :BBQvi.                                              ");        
$display("\033[37m                                                              .i7ssrvs7         \033[32m     BBBBBBBBQi                                           ");        
$display("\033[37m                        .:r7rrrr:::.        .::::::...   .i7vr:.      .B:       \033[32m    :BBBP :7BBBB.                                         ");        
$display("\033[37m                      .Kv.........:rrvYr7v7rr:.....:rrirJr.   .rgBBBBg  Bi      \033[32m    BBBB     BBBB                                         ");        
$display("\033[37m                     7Q  :rubEPUri:.       ..:irrii:..    :bBBBBBBBBBBB  B      \033[32m   iBBBv     BBBB       vBr                               ");        
$display("\033[37m                    7B  BBBBBBBBBBBBBBB::BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB :R     \033[32m   BBBBBKrirBBBB.     :BBBBBB:                            ");        
$display("\033[37m                   Jd .BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB: Bi    \033[32m  rBBBBBBBBBBBR.    .BBBM:BBB                             ");        
$display("\033[37m                  uZ .BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB .B    \033[32m  BBBB   .::.      EBBBi :BBU                             ");        
$display("\033[37m                 7B .BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB  B    \033[32m MBBBr           vBBBu   BBB.                             ");        
$display("\033[37m                .B  BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB: JJ   \033[32m i7PB          iBBBBB.  iBBB                              ");        
$display("\033[37m                B. BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB  Lu             \033[32m  vBBBBPBBBBPBBB7       .7QBB5i                ");        
$display("\033[37m               Y1 KBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBi XBBBBBBBi :B            \033[32m :RBBB.  .rBBBBB.      rBBBBBBBB7              ");        
$display("\033[37m              :B .BBBBBBBBBBBBBsRBBBBBBBBBBBrQBBBBB. UBBBRrBBBBBBr 1BBBBBBBBB  B.          \033[32m    .       BBBB       BBBB  :BBBB             ");        
$display("\033[37m              Bi BBBBBBBBBBBBBi :BBBBBBBBBBE .BBK.  .  .   QBBBBBBBBBBBBBBBBBB  Bi         \033[32m           rBBBr       BBBB    BBBU            ");        
$display("\033[37m             .B .BBBBBBBBBBBBBBQBBBBBBBBBBBB       \033[38;2;242;172;172mBBv \033[37m.LBBBBBBBBBBBBBBBBBBBBBB. B7.:ii:   \033[32m           vBBB        .BBBB   :7i.            ");        
$display("\033[37m            .B  PBBBBBBBBBBBBBBBBBBBBBBBBBBBBbYQB. \033[38;2;242;172;172mBB: \033[37mBBBBBBBBBBBBBBBBBBBBBBBBB  Jr:::rK7 \033[32m             .7  BBB7   iBBBg                  ");        
$display("\033[37m           7M  PBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB  \033[38;2;242;172;172mBB. \033[37mBBBBBBBBBBBBBBBBBBBBBBB..i   .   v1                  \033[32mdBBB.   5BBBr                 ");        
$display("\033[37m          sZ .BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB  \033[38;2;242;172;172mBB. \033[37mBBBBBBBBBBBBBBBBBBBBBBBBBBB iD2BBQL.                 \033[32m ZBBBr  EBBBv     YBBBBQi     ");        
$display("\033[37m  .7YYUSIX5 .BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB  \033[38;2;242;172;172mBB. \033[37mBBBBBBBBBBBBBBBBBBBBBBBBY.:.      :B                 \033[32m  iBBBBBBBBD     BBBBBBBBB.   ");        
$display("\033[37m LB.        ..BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB. \033[38;2;242;172;172mBB: \033[37mBBBBBBBBBBBBBBBBBBBBBBBBMBBB. BP17si                 \033[32m    :LBBBr      vBBBi  5BBB   ");        
$display("\033[37m  KvJPBBB :BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB: \033[38;2;242;172;172mZB: \033[37mBBBBBBBBBBBBBBBBBBBBBBBBBsiJr .i7ssr:                \033[32m          ...   :BBB:   BBBu  ");        
$display("\033[37m i7ii:.   ::BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBj \033[38;2;242;172;172muBi \033[37mQBBBBBBBBBBBBBBBBBBBBBBBBi.ir      iB                \033[32m         .BBBi   BBBB   iMBu  ");        
$display("\033[37mDB    .  vBdBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBg \033[38;2;242;172;172m7Bi \033[37mBBBBBBBBBBBBBBBBBBBBBBBBBBBBB rBrXPv.                \033[32m          BBBX   :BBBr        ");        
$display("\033[37m :vQBBB. BQBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBQ \033[38;2;242;172;172miB: \033[37mBBBBBBBBBBBBBBBBBBBBBBBBBBBBB .L:ii::irrrrrrrr7jIr   \033[32m          .BBBv  :BBBQ        ");        
$display("\033[37m :7:.   .. 5BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB  \033[38;2;242;172;172mBr \033[37mBBBBBBBBBBBBBBBBBBBBBBBBBBBB:            ..... ..YB. \033[32m           .BBBBBBBBB:        ");        
$display("\033[37mBU  .:. BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB  \033[38;2;242;172;172mB7 \033[37mgBBBBBBBBBBBBBBBBBBBBBBBBBB. gBBBBBBBBBBBBBBBBBB. BL \033[32m             rBBBBB1.         ");        
$display("\033[37m rY7iB: BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB: \033[38;2;242;172;172mB7 \033[37mBBBBBBBBBBBBBBBBBBBBBBBBBB. QBBBBBBBBBBBBBBBBBi  v5                                ");        
$display("\033[37m     us EBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB \033[38;2;242;172;172mIr \033[37mBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBgu7i.:BBBBBBBr Bu                                 ");        
$display("\033[37m      B  7BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB.\033[38;2;242;172;172m:i \033[37mBBBBBBBBBBBBBBBBBBBBBBBBBBBv:.  .. :::  .rr    rB                                  ");        
$display("\033[37m      us  .BBBBBBBBBBBBBQLXBBBBBBBBBBBBBBBBBBBBBBBBq  .BBBBBBBBBBBBBBBBBBBBBBBBBv  :iJ7vri:::1Jr..isJYr                                   ");        
$display("\033[37m      B  BBBBBBB  MBBBM      qBBBBBBBBBBBBBBBBBBBBBB: BBBBBBBBBBBBBBBBBBBBBBBBBB  B:           iir:                                       ");        
$display("\033[37m     iB iBBBBBBBL       BBBP. :BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB  B.                                                       ");        
$display("\033[37m     P: BBBBBBBBBBB5v7gBBBBBB  BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB: Br                                                        ");        
$display("\033[37m     B  BBBs 7BBBBBBBBBBBBBB7 :BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB .B                                                         ");        
$display("\033[37m    .B :BBBB.  EBBBBBQBBBBBJ .BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB. B.                                                         ");        
$display("\033[37m    ij qBBBBBg          ..  .BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB .B                                                          ");        
$display("\033[37m    UY QBBBBBBBBSUSPDQL...iBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBK EL                                                          ");        
$display("\033[37m    B7 BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB: B:                                                          ");        
$display("\033[37m    B  BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBYrBB vBBBBBBBBBBBBBBBBBBBBBBBB. Ls                                                          ");        
$display("\033[37m    B  BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBi_  /UBBBBBBBBBBBBBBBBBBBBBBBBB. :B:                                                        ");        
$display("\033[37m   rM .BBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBB  ..IBBBBBBBBBBBBBBBBQBBBBBBBBBB  B                                                        ");        
$display("\033[37m   B  BBBBBBBBBdZBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBPBBBBBBBBBBBBEji:..     sBBBBBBBr Br                                                       ");        
$display("\033[37m  7B 7BBBBBBBr     .:vXQBBBBBBBBBBBBBBBBBBBBBBBBBQqui::..  ...i:i7777vi  BBBBBBr Bi                                                       ");        
$display("\033[37m  Ki BBBBBBB  rY7vr:i....  .............:.....  ...:rii7vrr7r:..      7B  BBBBB  Bi                                                       ");        
$display("\033[37m  B. BBBBBB  B:    .::ir77rrYLvvriiiiiiirvvY7rr77ri:..                 bU  iQBB:..rI                                                      ");        
$display("\033[37m.S: 7BBBBP  B.                                                          vI7.  .:.  B.                                                     ");        
$display("\033[37mB: ir:.   :B.                                                             :rvsUjUgU.                                                      ");        
$display("\033[37mrMvrrirJKur                                                                                                                               \033[m");
$display ("--------------------------------------------------------------------------------------------------------------------------------------------");
$display("                                                  Congratulations                                  ");
$display("                                               execution cycles = %8d", total_latency);
$display ("--------------------------------------------------------------------------------------------------------------------------------------------");
	
end endtask

task fail_task; begin
$display("\033[38;2;252;238;238m                                                                                                                                           ");      
$display("\033[38;2;252;238;238m                                                                                                :L777777v7.                                ");
$display("\033[31m  i:..::::::i.      :::::         ::::    .:::.       \033[38;2;252;238;238m                                       .vYr::::::::i7Lvi                             ");
$display("\033[31m  BBBBBBBBBBBi     iBBBBBL       .BBBB    7BBB7       \033[38;2;252;238;238m                                      JL..\033[38;2;252;172;172m:r777v777i::\033[38;2;252;238;238m.ijL                           ");
$display("\033[31m  BBBB.::::ir.     BBB:BBB.      .BBBv    iBBB:       \033[38;2;252;238;238m                                    :K: \033[38;2;252;172;172miv777rrrrr777v7:.\033[38;2;252;238;238m:J7                         ");
$display("\033[31m  BBBQ            :BBY iBB7       BBB7    :BBB:       \033[38;2;252;238;238m                                   :d \033[38;2;252;172;172m.L7rrrrrrrrrrrrr77v: \033[38;2;252;238;238miI.                       ");
$display("\033[31m  BBBB            BBB. .BBB.      BBB7    :BBB:       \033[38;2;252;238;238m                                  .B \033[38;2;252;172;172m.L7rrrrrrrrrrrrrrrrr7v..\033[38;2;252;238;238mBr                      ");
$display("\033[31m  BBBB:r7vvj:    :BBB   gBBs      BBB7    :BBB:       \033[38;2;252;238;238m                                  S:\033[38;2;252;172;172m v7rrrrrrrrrrrrrrrrrrr7v. \033[38;2;252;238;238mB:                     ");
$display("\033[31m  BBBBBBBBBB7    BBB:   .BBB.     BBB7    :BBB:       \033[38;2;252;238;238m                                 .D \033[38;2;252;172;172mi7rrrrrrr777rrrrrrrrrrr7v. \033[38;2;252;238;238mB.                    ");
$display("\033[31m  BBBB    ..    iBBBBBBBBBBBP     BBB7    :BBB:       \033[38;2;252;238;238m                                 rv\033[38;2;252;172;172m v7rrrrrr7rirv7rrrrrrrrrr7v \033[38;2;252;238;238m:I                    ");
$display("\033[31m  BBBB          BBBBi7vviQBBB.    BBB7    :BBB.       \033[38;2;252;238;238m                                 2i\033[38;2;252;172;172m.v7rrrrrr7i  :v7rrrrrrrrrrvi \033[38;2;252;238;238mB:                   ");
$display("\033[31m  BBBB         rBBB.      BBBQ   .BBBv    iBBB2ir777L7\033[38;2;252;238;238m                                 2i.\033[38;2;252;172;172mv7rrrrrr7v \033[38;2;252;238;238m:..\033[38;2;252;172;172mv7rrrrrrrrr77 \033[38;2;252;238;238mrX                   ");
$display("\033[31m .BBBB        :BBBB       BBBB7  .BBBB    7BBBBBBBBBBB\033[38;2;252;238;238m                                 Yv \033[38;2;252;172;172mv7rrrrrrrv.\033[38;2;252;238;238m.B \033[38;2;252;172;172m.vrrrrrrrrrrL.\033[38;2;252;238;238m:5                   ");
$display("\033[31m  . ..        ....         ...:   ....    ..   .......\033[38;2;252;238;238m                                 .q \033[38;2;252;172;172mr7rrrrrrr7i \033[38;2;252;238;238mPv \033[38;2;252;172;172mi7rrrrrrrrrv.\033[38;2;252;238;238m:S                   ");
$display("\033[38;2;252;238;238m                                                                                        Lr \033[38;2;252;172;172m77rrrrrr77 \033[38;2;252;238;238m:B. \033[38;2;252;172;172mv7rrrrrrrrv.\033[38;2;252;238;238m:S                   ");
$display("\033[38;2;252;238;238m                                                                                         B: \033[38;2;252;172;172m7v7rrrrrv. \033[38;2;252;238;238mBY \033[38;2;252;172;172mi7rrrrrrr7v \033[38;2;252;238;238miK                   ");
$display("\033[38;2;252;238;238m                                                                              .::rriii7rir7. \033[38;2;252;172;172m.r77777vi \033[38;2;252;238;238m7B  \033[38;2;252;172;172mvrrrrrrr7r \033[38;2;252;238;238m2r                   ");
$display("\033[38;2;252;238;238m                                                                       .:rr7rri::......    .     \033[38;2;252;172;172m.:i7s \033[38;2;252;238;238m.B. \033[38;2;252;172;172mv7rrrrr7L..\033[38;2;252;238;238mB                    ");
$display("\033[38;2;252;238;238m                                                        .::7L7rriiiirr77rrrrrrrr72BBBBBBBBBBBBvi:..  \033[38;2;252;172;172m.  \033[38;2;252;238;238mBr \033[38;2;252;172;172m77rrrrrvi \033[38;2;252;238;238mKi                    ");
$display("\033[38;2;252;238;238m                                                    :rv7i::...........    .:i7BBBBQbPPPqPPPdEZQBBBBBr:.\033[38;2;252;238;238m ii \033[38;2;252;172;172mvvrrrrvr \033[38;2;252;238;238mvs                     ");
$display("\033[38;2;252;238;238m                    .S77L.                      .rvi:. ..:r7QBBBBBBBBBBBgri.    .:BBBPqqKKqqqqPPPPPEQBBBZi  \033[38;2;252;172;172m:777vi \033[38;2;252;238;238mvI                      ");
$display("\033[38;2;252;238;238m                    B: ..Jv                   isi. .:rBBBBBQZPPPPqqqPPdERBBBBBi.    :BBRKqqqqqqqqqqqqPKDDBB:  \033[38;2;252;172;172m:7. \033[38;2;252;238;238mJr                       ");
$display("\033[38;2;252;238;238m                   vv SB: iu                rL: .iBBBQEPqqPPqqqqqqqqqqqqqPPPPbQBBB:   .EBQKqqqqqqPPPqqKqPPgBB:  .B:                        ");
$display("\033[38;2;252;238;238m                  :R  BgBL..s7            rU: .qBBEKPqqqqqqqqqqqqqqqqqqqqqqqqqPPPEBBB:   EBEPPPEgQBBQEPqqqqKEBB: .s                        ");
$display("\033[38;2;252;238;238m               .U7.  iBZBBBi :ji         5r .MBQqPqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqPKgBB:  .BBBBBdJrrSBBQKqqqqKZB7  I:                      ");
$display("\033[38;2;252;238;238m              v2. :rBBBB: .BB:.ru7:    :5. rBQqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqPPBB:  :.        .5BKqqqqqqBB. Kr                     ");
$display("\033[38;2;252;238;238m             .B .BBQBB.   .RBBr  :L77ri2  BBqPqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqPbBB   \033[38;2;252;172;172m.irrrrri  \033[38;2;252;238;238mQQqqqqqqKRB. 2i                    ");
$display("\033[38;2;252;238;238m              27 :BBU  rBBBdB \033[38;2;252;172;172m iri::::: \033[38;2;252;238;238m.BQKqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqKRBs\033[38;2;252;172;172mirrr7777L: \033[38;2;252;238;238m7BqqqqqqqXZB. BLv772i              ");
$display("\033[38;2;252;238;238m               rY  PK  .:dPMB \033[38;2;252;172;172m.Y77777r.\033[38;2;252;238;238m:BEqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqPPBqi\033[38;2;252;172;172mirrrrrv: \033[38;2;252;238;238muBqqqqqqqqqgB  :.:. B:             ");
$display("\033[38;2;252;238;238m                iu 7BBi  rMgB \033[38;2;252;172;172m.vrrrrri\033[38;2;252;238;238mrBEqKqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqPQgi\033[38;2;252;172;172mirrrrv. \033[38;2;252;238;238mQQqqqqqqqqqXBb .BBB .s:.           ");
$display("\033[38;2;252;238;238m                i7 BBdBBBPqbB \033[38;2;252;172;172m.vrrrri\033[38;2;252;238;238miDgPPbPqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqPQDi\033[38;2;252;172;172mirr77 \033[38;2;252;238;238m:BdqqqqqqqqqqPB. rBB. .:iu7         ");
$display("\033[38;2;252;238;238m                iX.:iBRKPqKXB.\033[38;2;252;172;172m 77rrr\033[38;2;252;238;238mi7QPBBBBPqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqPB7i\033[38;2;252;172;172mrr7r \033[38;2;252;238;238m.vBBPPqqqqqqKqBZ  BPBgri: 1B        ");
$display("\033[38;2;252;238;238m                 ivr .BBqqKXBi \033[38;2;252;172;172mr7rri\033[38;2;252;238;238miQgQi   QZKqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqPEQi\033[38;2;252;172;172mirr7r.  \033[38;2;252;238;238miBBqPqqqqqqPB:.QPPRBBB LK        ");
$display("\033[38;2;252;238;238m                   :I. iBgqgBZ \033[38;2;252;172;172m:7rr\033[38;2;252;238;238miJQPB.   gRqqqqqqqqPPPPPPPPqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqPQ7\033[38;2;252;172;172mirrr7vr.  \033[38;2;252;238;238mUBqqPPgBBQPBBKqqqKB  B         ");
$display("\033[38;2;252;238;238m                     v7 .BBR: \033[38;2;252;172;172m.r7ri\033[38;2;252;238;238miggqPBrrBBBBBBBBBBBBBBBBBBQEPPqqPPPqqqqqqqqqqqqqqqqqqqqqqqqqPgPi\033[38;2;252;172;172mirrrr7v7  \033[38;2;252;238;238mrBPBBP:.LBbPqqqqqB. u.        ");
$display("\033[38;2;252;238;238m                      .j. . \033[38;2;252;172;172m :77rr\033[38;2;252;238;238miiBPqPbBB::::::.....:::iirrSBBBBBBBQZPPPPPqqqqqqqqqqqqqqqqqqqqEQi\033[38;2;252;172;172mirrrrrr7v \033[38;2;252;238;238m.BB:     :BPqqqqqDB .B        ");
$display("\033[38;2;252;238;238m                       YL \033[38;2;252;172;172m.i77rrrr\033[38;2;252;238;238miLQPqqKQJ. \033[38;2;252;172;172m ............       \033[38;2;252;238;238m..:irBBBBBBZPPPqqqqqqqPPBBEPqqqdRr\033[38;2;252;172;172mirrrrrr7v \033[38;2;252;238;238m.B  .iBB  dQPqqqqPBi Y:       ");
$display("\033[38;2;252;238;238m                     :U:.\033[38;2;252;172;172mrv7rrrrri\033[38;2;252;238;238miPgqqqqKZB.\033[38;2;252;172;172m.v77777777777777ri::..   \033[38;2;252;238;238m  ..:rBBBBQPPqqqqPBUvBEqqqPRr\033[38;2;252;172;172mirrrrrrvi\033[38;2;252;238;238m iB:RBBbB7 :BQqPqKqBR r7       ");
$display("\033[38;2;252;238;238m                    iI.\033[38;2;252;172;172m.v7rrrrrrri\033[38;2;252;238;238midgqqqqqKB:\033[38;2;252;172;172m 77rrrrrrrrrrrrr77777777ri:..   \033[38;2;252;238;238m .:1BBBEPPB:   BbqqPQr\033[38;2;252;172;172mirrrr7vr\033[38;2;252;238;238m .BBBZPqqDB  .JBbqKPBi vi       ");
$display("\033[38;2;252;238;238m                   :B \033[38;2;252;172;172miL7rrrrrrrri\033[38;2;252;238;238mibgqqqqqqBr\033[38;2;252;172;172m r7rrrrrrrrrrrrrrrrrrrrr777777ri:.  \033[38;2;252;238;238m .iBBBBi  .BbqqdRr\033[38;2;252;172;172mirr7v7: \033[38;2;252;238;238m.Bi.dBBPqqgB:  :BPqgB  B        ");
$display("\033[38;2;252;238;238m                   .K.i\033[38;2;252;172;172mv7rrrrrrrri\033[38;2;252;238;238miZgqqqqqqEB \033[38;2;252;172;172m.vrrrrrrrrrrrrrrrrrrrrrrrrrrr777vv7i.  \033[38;2;252;238;238m :PBBBBPqqqEQ\033[38;2;252;172;172miir77:  \033[38;2;252;238;238m:BB:  .rBPqqEBB. iBZB. Rr        ");
$display("\033[38;2;252;238;238m                    iM.:\033[38;2;252;172;172mv7rrrrrrrri\033[38;2;252;238;238mUQPqqqqqPBi\033[38;2;252;172;172m i7rrrrrrrrrrrrrrrrrrrrrrrrr77777i.   \033[38;2;252;238;238m.  :BddPqqqqEg\033[38;2;252;172;172miir7. \033[38;2;252;238;238mrBBPqBBP. :BXKqgB  BBB. 2r         ");
$display("\033[38;2;252;238;238m                     :U:.\033[38;2;252;172;172miv77rrrrri\033[38;2;252;238;238mrBPqqqqqqPB: \033[38;2;252;172;172m:7777rrrrrrrrrrrrrrr777777ri.   \033[38;2;252;238;238m.:uBBBBZPqqqqqqPQL\033[38;2;252;172;172mirr77 \033[38;2;252;238;238m.BZqqPB:  qMqqPB. Yv:  Ur          ");
$display("\033[38;2;252;238;238m                       1L:.\033[38;2;252;172;172m:77v77rii\033[38;2;252;238;238mqQPqqqqqPbBi \033[38;2;252;172;172m .ir777777777777777ri:..   \033[38;2;252;238;238m.:rBBBRPPPPPqqqqqqqgQ\033[38;2;252;172;172miirr7vr \033[38;2;252;238;238m:BqXQ: .BQPZBBq ...:vv.           ");
$display("\033[38;2;252;238;238m                         LJi..\033[38;2;252;172;172m::r7rii\033[38;2;252;238;238mRgKPPPPqPqBB:.  \033[38;2;252;172;172m ............     \033[38;2;252;238;238m..:rBBBBPPqqKKKKqqqPPqPbB1\033[38;2;252;172;172mrvvvvvr  \033[38;2;252;238;238mBEEDQBBBBBRri. 7JLi              ");
$display("\033[38;2;252;238;238m                           .jL\033[38;2;252;172;172m  777rrr\033[38;2;252;238;238mBBBBBBgEPPEBBBvri:::::::::irrrbBBBBBBDPPPPqqqqqqXPPZQBBBBr\033[38;2;252;172;172m.......\033[38;2;252;238;238m.:BBBBg1ri:....:rIr                 ");
$display("\033[38;2;252;238;238m                            vI \033[38;2;252;172;172m:irrr:....\033[38;2;252;238;238m:rrEBBBBBBBBBBBBBBBBBBBBBBBBBBBBBQQBBBBBBBBBBBBBQr\033[38;2;252;172;172mi:...:.   \033[38;2;252;238;238m.:ii:.. .:.:irri::                    ");
$display("\033[38;2;252;238;238m                             71vi\033[38;2;252;172;172m:::irrr::....\033[38;2;252;238;238m    ...:..::::irrr7777777777777rrii::....  ..::irvrr7sUJYv7777v7ii..                         ");
$display("\033[38;2;252;238;238m                               .i777i. ..:rrri77rriiiiiii:::::::...............:::iiirr7vrrr:.                                             ");
$display("\033[38;2;252;238;238m                                                      .::::::::::::::::::::::::::::::                                                      \033[m");

end endtask

function Index Max(Index a, Index b, Index c, Index d);
    Index tmp1, tmp2;

    tmp1 = (a > b) ? a : b;
    tmp2 = (c > d) ? c : d;
    Max = (tmp1 > tmp2) ? tmp1 : tmp2;
endfunction

function Index Min(Index a, Index b, Index c, Index d);
    Index tmp1, tmp2;

    tmp1 = (a < b) ? a : b;
    tmp2 = (c < d) ? c : d;
    Min = (tmp1 < tmp2) ? tmp1 : tmp2;
endfunction

function Index Second(Index a, Index b, Index c, Index d);
    Index tmp1, tmp2, tmp3, tmp4, tmp5, tmp6;

    tmp1 = (a > b) ? a : b;
    tmp2 = (a > b) ? b : a;
    tmp3 = (c > d) ? c : d;
    tmp4 = (c > d) ? d : c;
    tmp5 = (tmp1 > tmp3) ? tmp3 : tmp1;
    tmp6 = (tmp2 > tmp4) ? tmp2 : tmp4;
    Second = (tmp5 > tmp6) ? tmp5 : tmp6;
endfunction

function Index Third(Index a, Index b, Index c, Index d);
    Index tmp1, tmp2, tmp3, tmp4, tmp5, tmp6;

    tmp1 = (a > b) ? a : b;
    tmp2 = (a > b) ? b : a;
    tmp3 = (c > d) ? c : d;
    tmp4 = (c > d) ? d : c;
    tmp5 = (tmp1 > tmp3) ? tmp3 : tmp1;
    tmp6 = (tmp2 > tmp4) ? tmp2 : tmp4;
    Third = (tmp5 > tmp6) ? tmp6 : tmp5;
endfunction



endprogram
