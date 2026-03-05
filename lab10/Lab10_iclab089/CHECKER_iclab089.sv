/*
++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
NYCU Institute of Electronic
2023 Autumn IC Design Laboratory 
Lab10: SystemVerilog Coverage & Assertion
File Name   : CHECKER.sv
Module Name : CHECKER
Release version : v1.0 (Release Date: Nov-2023)
Author : Jui-Huang Tsai (erictsai.10@nycu.edu.tw)
//   (C) Copyright Laboratory System Integration and Silicon Implementation
//   All Right Reserved
++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
*/

`include "Usertype.sv"
module Checker(input clk, INF.CHECKER inf);
import usertype::*;

// integer fp_w;

// initial begin
// fp_w = $fopen("out_valid.txt", "w");
// end

/**
 * This section contains the definition of the class and the instantiation of the object.
 *  * 
 * The always_ff blocks update the object based on the values of valid signals.
 * When valid signal is true, the corresponding property is updated with the value of inf.D
 */

class Formula_and_mode;
    Formula_Type f_type;
    Mode f_mode;
endclass

Action act_id;
Formula_and_mode fm_info = new();

always_ff @(posedge clk) begin
    if(inf.formula_valid)
        fm_info.f_type = inf.D.d_formula[0];

    if(inf.mode_valid)
        fm_info.f_mode = inf.D.d_mode[0];

    if(inf.sel_action_valid)
        act_id = inf.D.d_act[0];
end

/*
1. Each case of Formula_type should be selected at least 150 times
*/
covergroup Spec1 @(posedge clk iff inf.formula_valid);
    option.per_instance = 1;
    option.at_least = 150;
    coverpoint fm_info.f_type{
        bins fm_f_type [] = {[Formula_A:Formula_H]};
    }
endgroup

/*
2. Each case of Mode should be selected at least 150 times
*/
covergroup Spec2 @(posedge clk iff inf.mode_valid);
    option.per_instance = 1;
    option.at_least = 150;
    coverpoint fm_info.f_mode{
        bins fm_f_mode[] = {[Insensitive:Sensitive]};
    }
endgroup

/*
3. Cross bin for Spec1 and Spec2. Each combination should be at least selected 150 times
*/
covergroup Spec3 @(posedge clk iff (inf.date_valid && act_id == Index_Check));
    option.per_instance = 1;
    option.at_least = 150;
    coverpoint fm_info.f_type{
        bins fm_f_type [] = {[Formula_A:Formula_H]};
    }
    coverpoint fm_info.f_mode{
        bins fm_f_mode [] = {[Insensitive:Sensitive]};
    }
    cross fm_info.f_type, fm_info.f_mode;
endgroup

/*
4. Output warn_msg should be "No Warn", "Date Warn", "Data Warn", "Risk Warn", each at least 50 times
*/
covergroup Spec4 @(posedge clk iff inf.out_valid);
    option.per_instance = 1;
    option.at_least = 50;
    coverpoint inf.warn_msg{
        bins warn_msg_type [] = {[No_Warn:Data_Warn]};
    }
endgroup

/*
5. transition bin from [index_check:check_valid_date] to [index_check:check_valid_date], each hit at least 300 times
*/
covergroup Spec5 @(posedge clk iff inf.sel_action_valid);
    option.per_instance = 1;
    option.at_least = 300;
    coverpoint inf.D.d_act[0] {
        bins act_trans [] = ([Index_Check:Check_Valid_Date] => [Index_Check:Check_Valid_Date]);
    }
endgroup

/*
6.	Create a covergroup for variation of Update action with auto_bin_max = 32, and each bin have to hit at least one time.
*/
covergroup Spec6 @(posedge clk iff (inf.index_valid && inf.D.d_act[0] == Update));
    option.per_instance = 1;
    option.at_least = 1;
    coverpoint inf.D.d_index[0] {
        option.auto_bin_max = 32;
    }
endgroup

/*
    Create instances of Spec1, Spec2, Spec3, Spec4, Spec5, and Spec6
*/
Spec1 cov_inst_1 = new();
Spec2 cov_inst_2 = new();
Spec3 cov_inst_3 = new();
Spec4 cov_inst_4 = new();
Spec5 cov_inst_5 = new();
Spec6 cov_inst_6 = new();

//================================================================
//                         Assertion
//================================================================

logic [2:0] cntr;
always_ff @(posedge clk or negedge inf.rst_n) begin
    if(!inf.rst_n)
        cntr <= 0;
    else begin
        if(inf.index_valid) begin
            if(cntr > 3)
                cntr <= 0;
            else
                cntr <= cntr + 1;
        end
        else if(inf.sel_action_valid)
            cntr <= 0;
        else
            cntr <= cntr;
    end
end


/*
1. all output signals should be 0 after reset
*/

always @(negedge inf.rst_n) begin
    #1;
    assert_1 : assert (
        (inf.out_valid === 0 && inf.AR_VALID === 0   && 
         inf.AR_ADDR === 0     && inf.R_READY === 0  && inf.AW_VALID === 0   && 
         inf.AW_ADDR === 0     && inf.W_VALID === 0  && inf.W_DATA === 0     && 
         inf.B_READY === 0     && inf.warn_msg === 0   && inf.complete === 0)
    )
    else begin
        $fatal(0, "Assertion 1 is violated");
    end
end

/*
2. Latency should be less than 1000 cycles
*/
assert_2_1 : assert property (@(negedge clk) (act_id == Index_Check && inf.index_valid && cntr == 3) |-> (##[1:1000] inf.out_valid))
else begin
    $fatal(0, "Assertion 2 is violated");
end

assert_2_2 : assert property (@(negedge clk) (act_id == Update && inf.index_valid && cntr == 3) |-> (##[1:1000] inf.out_valid))
else begin
    $fatal(0, "Assertion 2 is violated");
end

assert_2_3 : assert property (@(negedge clk) (act_id == Check_Valid_Date && inf.data_no_valid) |-> (##[1:1000] inf.out_valid))
else begin
    $fatal(0, "Assertion 2 is violated");
end

/*
3. if action completed( = 1), warn_msg should be No_Warn
*/
assert_3 : assert property (@(negedge clk) (inf.complete) |-> (inf.warn_msg == No_Warn))
else begin
    $fatal(0, "Assertion 3 is violated");
end

/*
4. Next input valid will be valid 1~4 cycles after previous input fall
*/
assert_4_1_1 : assert property (@(negedge clk) (inf.sel_action_valid === 1) |-> ((##[1:4] (inf.formula_valid === 1 || inf.date_valid === 1))))
else begin
    $fatal(0, "Assertion 4 is violated");
end
assert_4_1_2 : assert property (@(negedge clk) (inf.formula_valid === 1) |-> (##[1:4] (inf.mode_valid === 1)))
else begin
    $fatal(0, "Assertion 4 is violated");
end
assert_4_1_3 : assert property (@(negedge clk) (inf.mode_valid === 1) |-> (##[1:4] (inf.date_valid === 1)))
else begin
    $fatal(0, "Assertion 4 is violated");
end
assert_4_1_4 : assert property (@(negedge clk) (inf.date_valid === 1) |-> (##[1:4] (inf.data_no_valid === 1)))
else begin
    $fatal(0, "Assertion 4 is violated");
end

assert_4_2_1 : assert property (@(negedge clk) ((act_id === Index_Check || act_id === Update) && inf.data_no_valid === 1) |-> (##[1:4] (inf.index_valid === 1)))
else begin
    $fatal(0, "Assertion 4 is violated");
end

assert_4_2_2 : assert property (@(negedge clk) ((inf.index_valid === 1) && cntr == 1) |-> (##[1:4](inf.index_valid === 1 && cntr == 2)))
else begin
    $fatal(0, "Assertion 4 is violated");
end

assert_4_2_3 : assert property (@(negedge clk) ((inf.index_valid === 1) && cntr == 2) |-> (##[1:4](inf.index_valid === 1 && cntr == 3)))
else begin
    $fatal(0, "Assertion 4 is violated");
end

assert_4_2_4 : assert property (@(negedge clk) ((inf.index_valid === 1) && cntr == 3) |-> (##[1:4](inf.index_valid === 1 && cntr == 4)))
else begin
    $fatal(0, "Assertion 4 is violated");
end

/*
5. all input signals won't overlap each other
*/
logic [2:0] valid_counts;
assign valid_counts = inf.sel_action_valid + inf.formula_valid + inf.mode_valid + inf.date_valid + inf.data_no_valid + inf.index_valid;
assert_5 : assert property (@(posedge clk) (valid_counts <= 1))
else begin
    $fatal(0, "Assertion 5 is violated");
end

/*
6. outvalid can only be high for 1 cycle
*/
assert_6 : assert property (@(negedge clk) ((inf.out_valid) |=> (!inf.out_valid)))
else begin
    $fatal(0, "Assertion 6 is violated");
end

/*
7. next operation will be valid 1~4 cycles after out_valid fall
*/
assert_7 : assert property (@(negedge clk) ((inf.out_valid) |=> ##[1:4] (inf.sel_action_valid)))
else begin
    $fatal(0, "Assertion 7 is violated");
end

/*
8. input date from pattern should adhere to the real calendar
*/
always @(negedge clk) begin
    if(inf.date_valid) begin
        assert ((inf.D.d_date[0].M <= 12 && inf.D.d_date[0] >= 1) && ((inf.D.d_date[0].M == 2 && (inf.D.d_date[0].D <= 28 && inf.D.d_date[0].D >= 1)) || 
                ((inf.D.d_date[0].M == 4 || inf.D.d_date[0].M == 6 || inf.D.d_date[0].M == 9 || inf.D.d_date[0].M == 11) && (inf.D.d_date[0].D >= 1 && inf.D.d_date[0].D <= 30)) || 
                ((inf.D.d_date[0].M == 1 || inf.D.d_date[0].M == 3 || inf.D.d_date[0].M == 5 || inf.D.d_date[0].M == 7 || inf.D.d_date[0].M == 8 || inf.D.d_date[0].M == 10 || inf.D.d_date[0].M == 12) && (inf.D.d_date[0].D >= 1 && inf.D.d_date[0].D <= 31))))
        else begin
            $fatal(0, "Assertion 8 is violated");
        end
    end
end

/*
9. ar_valid shouldn't overlap aw_valid
*/
//posedge so have time to reset?
assert_9 : assert property (@(negedge clk) (!(inf.AR_VALID === 1 && inf.AW_VALID === 1)))
else begin
    $fatal(0, "Assertion 9 is violated");
end



endmodule