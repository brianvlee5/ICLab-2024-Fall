module Program(input clk, INF.Program_inf inf);
import usertype::*;

typedef enum logic [3:0]{ 
    IDLE,
    READ_DRAM,
    CHECK_DATE,
    WRITE_DRAM,
    WAIT_BVALID,
    OUTPUT,
    IC_READ_INPUT,
    IC_CAL_FORMULA,
    IC_DIV,
    U_READ_INPUT,
    U_CAL_NEW_I, 
    CVD_READ_INPUT
} states;

//===============================================================
//                   Parameter & Integer
//===============================================================
integer i, j;
//===============================================================
//                   Logic declare
//===============================================================
states current_state, next_state;
logic [3:0] cntr;
logic [7:0] dram_no_reg;
Warn_Msg warn_msg_reg;
Action act_reg;
Formula_Type formula_reg;
Mode mode_reg;
Date today_date_reg, dram_date_reg;
Index TI_a_reg, TI_b_reg, TI_c_reg, TI_d_reg;
Index I_a_reg, I_b_reg, I_c_reg, I_d_reg;
Index G_a_reg, G_b_reg, G_c_reg, G_d_reg;
Index NI_a_reg, NI_b_reg, NI_c_reg, NI_d_reg;
Index sort_index_reg [0:3];
Index result;
logic [10:0] threshold;


logic [11:0] add_12b_ina [0:1];
logic [11:0] add_12b_inb [0:1];
logic [12:0] add_12b_out [0:1];

logic [12:0] add_13b_ina;
logic [12:0] add_13b_inb;
logic [13:0] add_13b_out;

logic [12:0] add_12b_out_reg [0:1];
logic [13:0] add_13b_out_reg;
Index abs_sub_ina [0:3];
Index abs_sub_inb [0:3];
Index abs_sub_out [0:3];
Index sort_index_in [0:3];
Index sort_index_out [0:3];
logic [13:0] div_in;
logic [11:0] div_out;
Index l_add_ina [0:3];
Index l_add_inb [0:3];
Index l_add_out [0:3];
logic out_of_bound [0:3];

logic complete_reg;
Warn_Msg warn_msg_wire;

logic [13:0] divident_reg;
logic [12:0] divisor_reg;
logic [13:0] divident_out;
logic [12:0] divisor_out;
logic div_out_reg [0:11];
logic div_ans_out;


//===============================================================
//                       State
//===============================================================
always_ff @(posedge clk or negedge inf.rst_n) begin
    if(!inf.rst_n)
        current_state <= IDLE;
    else
        current_state <= next_state;
end

always_comb begin
    case(current_state)
        IDLE: begin
            if(inf.sel_action_valid) begin
                case(inf.D.d_act[0])
                    Index_Check: next_state = IC_READ_INPUT;
                    Update: next_state = U_READ_INPUT;
                    Check_Valid_Date: next_state = CVD_READ_INPUT;
                    default: next_state = 'dx;
                endcase
            end
            else
                next_state = IDLE;
        end
        IC_READ_INPUT: begin
            if(cntr == 3 && inf.index_valid) begin//read all inputs
                next_state = READ_DRAM;
            end
            else
                next_state = IC_READ_INPUT;
        end
        IC_CAL_FORMULA: begin
            if(cntr == 7)
                next_state = (formula_reg == Formula_F) ? IC_DIV : OUTPUT;
            else
                next_state = IC_CAL_FORMULA;
        end
        IC_DIV: begin
            if(cntr == 12) begin
                next_state = OUTPUT;
            end
            else begin
                next_state = IC_DIV;
            end
        end
        U_READ_INPUT: begin
            if(cntr == 3 && inf.index_valid) begin//read all inputs
                next_state = READ_DRAM;
            end
            else
                next_state = U_READ_INPUT;
        end
        U_CAL_NEW_I: begin
            next_state = WRITE_DRAM;
        end
        READ_DRAM: begin
            if(inf.R_VALID) begin
                case(act_reg)
                    Index_Check, Check_Valid_Date: next_state = CHECK_DATE;
                    Update: next_state = U_CAL_NEW_I;
                    default: next_state = 'dx;
                endcase
            end
            else
                next_state = READ_DRAM;
        end
        WRITE_DRAM: begin
            if(inf.W_READY)
                next_state = WAIT_BVALID;
            else
                next_state = WRITE_DRAM;
        end
        WAIT_BVALID: begin
            if(inf.B_VALID)
                next_state = OUTPUT;
            else
                next_state = WAIT_BVALID;
        end
        CVD_READ_INPUT: begin
            if(inf.data_no_valid)
                next_state = READ_DRAM;
            else
                next_state = CVD_READ_INPUT;
        end
        CHECK_DATE: begin
            case(act_reg)
                Index_Check: begin
                    if(warn_msg_wire == Date_Warn)
                        next_state = OUTPUT;
                    else
                        next_state = IC_CAL_FORMULA;
                end
                Check_Valid_Date: next_state = OUTPUT;
                default: next_state = 'dx;
            endcase
        end
        OUTPUT: next_state = IDLE;
        default: next_state = 'dx;
    endcase
end

always_ff @(posedge clk or negedge inf.rst_n) begin
    if(!inf.rst_n) 
        cntr <= 0;
    else begin
        case(current_state)
            IDLE: cntr <= 0;
            IC_READ_INPUT, U_READ_INPUT: begin
                if(inf.index_valid)
                    cntr <= cntr + 1;
                else
                    cntr <= cntr;
            end
            IC_CAL_FORMULA: begin
                if(cntr > 6)
                    cntr <= 0;
                else
                    cntr <= cntr + 1;
            end
            IC_DIV: begin
                if(cntr > 11)
                    cntr <= 0;
                else
                    cntr <= cntr + 1;
            end
            default: begin
                cntr <= 0;
            end
        endcase
    end
end

//===============================================================
//                     Input Store
//===============================================================
//w/o index
always_ff @(posedge clk or negedge inf.rst_n) begin
    if(!inf.rst_n) begin
        act_reg         <= 0;
        formula_reg     <= 0;
        mode_reg        <= 0;
        today_date_reg  <= 0;
        dram_no_reg     <= 0;
    end
    else begin
        if(inf.sel_action_valid) 
            act_reg <= inf.D.d_act[0];
        else
            act_reg <= act_reg;

        if(inf.formula_valid) 
            formula_reg <= inf.D.d_formula[0];
        else
            formula_reg <= formula_reg;

        if(inf.mode_valid) 
            mode_reg <= inf.D.d_mode[0];
        else
            mode_reg <= mode_reg;

        if(inf.date_valid) 
            today_date_reg <= inf.D.d_date[0];
        else
            today_date_reg <= today_date_reg;

        if(inf.data_no_valid) 
            dram_no_reg <= inf.D.d_data_no[0];
        else
            dram_no_reg <= dram_no_reg;
    end
end

//index
always_ff @(posedge clk) begin
    if(inf.index_valid) begin
        TI_a_reg <= (cntr == 0) ? inf.D.d_index[0] : TI_a_reg;
        TI_b_reg <= (cntr == 1) ? inf.D.d_index[0] : TI_b_reg;
        TI_c_reg <= (cntr == 2) ? inf.D.d_index[0] : TI_c_reg;
        TI_d_reg <= (cntr == 3) ? inf.D.d_index[0] : TI_d_reg;
    end
    else begin
        TI_a_reg <= TI_a_reg;
        TI_b_reg <= TI_b_reg;
        TI_c_reg <= TI_c_reg;
        TI_d_reg <= TI_d_reg;
    end
end

//===============================================================
//                       DRAM Store
//===============================================================

always_ff @(posedge clk) begin
    if(inf.R_VALID) begin
        I_a_reg         <= inf.R_DATA[63:52];
        I_b_reg         <= inf.R_DATA[51:40];
        I_c_reg         <= inf.R_DATA[31:20];
        I_d_reg         <= inf.R_DATA[19:8];
        dram_date_reg.M <= inf.R_DATA[39:32];
        dram_date_reg.D <= inf.R_DATA[7:0];
    end
    else begin
        I_a_reg         <= I_a_reg; 
        I_b_reg         <= I_b_reg; 
        I_c_reg         <= I_c_reg; 
        I_d_reg         <= I_d_reg; 
        dram_date_reg   <= dram_date_reg; 
    end
end


//===============================================================
//                       Result
//===============================================================
logic cmp_res [0:3];

always_ff @(posedge clk) begin
    if(current_state == IC_CAL_FORMULA) begin
        case(formula_reg)
            Formula_A, Formula_H: begin
                result <= add_13b_out_reg >> 2;
            end
            Formula_B: begin
                result <= sort_index_reg[0] - sort_index_reg[3];
            end
            Formula_C: begin
                result <= sort_index_reg[3];
            end
            Formula_D, Formula_E: begin
                result <= cmp_res[0] + cmp_res[1] + cmp_res[2] + cmp_res[3];
            end
            Formula_G: begin
                result <= add_13b_out_reg;
            end
            default: begin
                result <= 0;
            end
        endcase
    end
    else if(current_state == IC_DIV)
        result <= {div_out_reg[0], div_out_reg[1], div_out_reg[2], div_out_reg[3], div_out_reg[4], div_out_reg[5], div_out_reg[6], div_out_reg[7], div_out_reg[8], div_out_reg[9], div_out_reg[10], div_out_reg[11]};
    else
        result <= result;
    
end

always_ff @(posedge clk) begin
    case(formula_reg)
        Formula_A, Formula_C: begin
            case(mode_reg)
                Insensitive: threshold <= 'd2047;
                Normal:      threshold <= 'd1023;
                Sensitive:   threshold <= 'd511;
            endcase
        end
        Formula_D, Formula_E: begin
            case(mode_reg)
                Insensitive: threshold <= 'd3;
                Normal:      threshold <= 'd2;
                Sensitive:   threshold <= 'd1;
            endcase
        end
        Formula_B, Formula_F, Formula_G, Formula_H: begin
            case(mode_reg)
                Insensitive: threshold <= 'd800;
                Normal:      threshold <= 'd400;
                Sensitive:   threshold <= 'd200;
            endcase
        end
        default: threshold <= 0;
    endcase
end

always_comb begin
    case(formula_reg)
        Formula_D: begin
            cmp_res[0] = I_a_reg[11];
            cmp_res[1] = I_b_reg[11];
            cmp_res[2] = I_c_reg[11];
            cmp_res[3] = I_d_reg[11];
        end
        Formula_E: begin
            cmp_res[0] = I_a_reg >= TI_a_reg;
            cmp_res[1] = I_b_reg >= TI_b_reg;
            cmp_res[2] = I_c_reg >= TI_c_reg;
            cmp_res[3] = I_d_reg >= TI_d_reg;
        end
        default: begin
            cmp_res[0] = 0;
            cmp_res[1] = 0;
            cmp_res[2] = 0;
            cmp_res[3] = 0;
        end
    endcase
end

always_ff @(posedge clk) begin
    G_a_reg <= (act_reg[0]) ? l_add_out[0] : abs_sub_out[0];
    G_b_reg <= (act_reg[0]) ? l_add_out[1] : abs_sub_out[1];
    G_c_reg <= (act_reg[0]) ? l_add_out[2] : abs_sub_out[2];
    G_d_reg <= (act_reg[0]) ? l_add_out[3] : abs_sub_out[3];
end


//===============================================================
//                       Axi Lite
//===============================================================
//read addr
logic ar_valid_reg;
logic [23:0] test;

always_ff @(posedge clk or negedge inf.rst_n) begin
    if(!inf.rst_n)
        ar_valid_reg <= 0;
    else begin
        if(inf.data_no_valid)
            ar_valid_reg <= 1;
        else
            ar_valid_reg <= ar_valid_reg & (!inf.AR_READY);//if ar ready, then go down
    end
end
assign inf.AR_VALID = ar_valid_reg;
assign inf.AR_ADDR = (!inf.rst_n) ? 0 : (dram_no_reg << 3) + 'h10000;

//read
assign inf.R_READY = (!inf.rst_n) ? 0 : (current_state == READ_DRAM);

//write addr
logic aw_valid_reg;
logic w_valid_reg;

always_ff @(posedge clk or negedge inf.rst_n) begin
    if(!inf.rst_n)
        aw_valid_reg <= 0;
    else begin
        if(act_reg == Update && inf.R_VALID && current_state == READ_DRAM)
            aw_valid_reg <= 1;
        else
            aw_valid_reg <= aw_valid_reg & (!inf.AW_READY);//if ar ready, then go down
    end
end

assign inf.AW_VALID = aw_valid_reg; 
assign inf.AW_ADDR = (!inf.rst_n) ? 0 : (dram_no_reg << 3) + 'h10000;

//write 
assign inf.W_VALID = (!inf.rst_n) ? 0 : (current_state == WRITE_DRAM);
assign inf.W_DATA = (!inf.rst_n) ? 0 : {G_a_reg, G_b_reg, 4'b0, today_date_reg.M, G_c_reg, G_d_reg, 3'b0, today_date_reg.D};
assign inf.B_READY = (!inf.rst_n) ? 0 : 1'b1;


//===============================================================
//                       Output
//===============================================================
//regs
always_comb begin
    case(current_state)
        CHECK_DATE: begin
            if({today_date_reg.M, today_date_reg.D} < {dram_date_reg.M, dram_date_reg.D}) 
                warn_msg_wire = Date_Warn;
            else
                warn_msg_wire = No_Warn;
        end
        WRITE_DRAM: begin
            if(|{out_of_bound[0], out_of_bound[1], out_of_bound[2], out_of_bound[3]})
                warn_msg_wire = Data_Warn;
            else
                warn_msg_wire = No_Warn;
        end
        IC_CAL_FORMULA, IC_DIV: begin
            if(result >= threshold)
                warn_msg_wire = Risk_Warn;
            else
                warn_msg_wire = No_Warn;
        end
        default: warn_msg_wire = No_Warn;
    endcase
end

always_ff @(posedge clk or negedge inf.rst_n) begin
    if(!inf.rst_n)
        warn_msg_reg <= 0;
    else begin
        case(current_state)
            CHECK_DATE, WRITE_DRAM, IC_CAL_FORMULA, IC_DIV: warn_msg_reg <= warn_msg_wire;
            default: warn_msg_reg <= warn_msg_reg;
        endcase
    end
end

always_ff @(posedge clk or negedge inf.rst_n) begin
    if(!inf.rst_n)
        complete_reg <= 0;
    else begin
        if(warn_msg_reg == No_Warn)
            complete_reg <= 1;
        else
            complete_reg <= 0;
    end
end

//out valid
always_comb begin
    if(current_state == OUTPUT)
        inf.out_valid = 1; 
    else
        inf.out_valid = 0; 
end

always_comb begin 
    if(inf.out_valid) begin
        inf.warn_msg = warn_msg_reg;
        inf.complete = (warn_msg_reg == No_Warn);
    end
    else begin
        inf.warn_msg = 0;
        inf.complete = 0;
    end
end

//===============================================================
//                       Modules
//===============================================================

//in for add 12b
always_comb begin
    case(formula_reg)
        Formula_A: begin
            add_12b_ina[0] = I_a_reg;
            add_12b_ina[1] = I_b_reg;
            add_12b_inb[0] = I_c_reg;
            add_12b_inb[1] = I_d_reg;
        end
        Formula_F: begin
            add_12b_ina[0] = sort_index_reg[1];
            add_12b_ina[1] = sort_index_reg[2];
            add_12b_inb[0] = sort_index_reg[3];
            add_12b_inb[1] = 0;
        end
        Formula_G: begin
            add_12b_ina[0] = sort_index_reg[1] >> 2;
            add_12b_ina[1] = sort_index_reg[2] >> 2;
            add_12b_inb[0] = sort_index_reg[3] >> 1;
            add_12b_inb[1] = 0;
        end
        Formula_H: begin
            add_12b_ina[0] = G_a_reg;
            add_12b_ina[1] = G_b_reg;
            add_12b_inb[0] = G_c_reg;
            add_12b_inb[1] = G_d_reg;
        end
        default: begin
            add_12b_ina[0] = 0;
            add_12b_ina[1] = 0;
            add_12b_inb[0] = 0;
            add_12b_inb[1] = 0;
        end
    endcase
end

//in for add 12b
always_comb begin
    add_13b_ina = add_12b_out_reg[0];
    add_13b_inb = add_12b_out_reg[1];
end

always_ff @(posedge clk) begin
    add_12b_out_reg[0] <= add_12b_out[0];
    add_12b_out_reg[1] <= add_12b_out[1];
end

always_ff @(posedge clk) begin
    add_13b_out_reg <= add_13b_out;
end

//in for abs sub
always_comb begin
    abs_sub_ina[0] = I_a_reg;
    abs_sub_ina[1] = I_b_reg;
    abs_sub_ina[2] = I_c_reg;
    abs_sub_ina[3] = I_d_reg;
    abs_sub_inb[0] = TI_a_reg;
    abs_sub_inb[1] = TI_b_reg;
    abs_sub_inb[2] = TI_c_reg;
    abs_sub_inb[3] = TI_d_reg;
end



//in for sort
always_ff @(posedge clk) begin
    case(formula_reg)
        Formula_B, Formula_C: begin
            sort_index_in[0] <= I_a_reg;
            sort_index_in[1] <= I_b_reg;
            sort_index_in[2] <= I_c_reg;
            sort_index_in[3] <= I_d_reg;
        end
        Formula_F, Formula_G: begin
            sort_index_in[0] <= G_a_reg;
            sort_index_in[1] <= G_b_reg;
            sort_index_in[2] <= G_c_reg;
            sort_index_in[3] <= G_d_reg;
        end
        default: begin
            sort_index_in[0] <= 0;
            sort_index_in[1] <= 0;
            sort_index_in[2] <= 0;
            sort_index_in[3] <= 0;
        end
    endcase
end

//reg for sort
always_ff @(posedge clk) begin
    for(i=0; i<4; i+=1) sort_index_reg[i] <= sort_index_out[i];
end

//in for div3
//always_comb begin
//    div_in =  add_13b_out_reg;
//end
//
//always_ff @(posedge clk) begin
//    div_out_reg <= div_out;
//end

//in for div3 ver3
always_ff @(posedge clk) begin
    if(current_state == IC_CAL_FORMULA && cntr == 7) begin
        divident_reg <= add_13b_out_reg;
        divisor_reg <= 'b1100000000000;
    end
    else begin
        divident_reg <= divident_out;
        divisor_reg <= divisor_out;
    end
end

always_ff @(posedge clk) begin
    if(current_state == IC_DIV) begin
        div_out_reg[cntr] <= div_ans_out;
    end
    else
        for(int i=0; i<12; i+=1) div_out_reg[i] <= 0;
end

//in for limit add
always_comb begin
    //case(cntr)
    //    0: begin
    //        l_add_ina[0] = I_a_reg; l_add_inb[0] = TI_a_reg;
    //    end
    //    1: begin
    //        l_add_ina[0] = I_b_reg; l_add_inb[0] = TI_b_reg;
    //    end
    //    2: begin
    //        l_add_ina[0] = I_c_reg; l_add_inb[0] = TI_c_reg;
    //    end
    //    3: begin
    //        l_add_ina[0] = I_d_reg; l_add_inb[0] = TI_d_reg;
    //    end
    //    default: begin
    //        l_add_ina[0] = 0; l_add_inb[0] = 0;
    //    end
    //endcase
    l_add_ina[0] = I_a_reg; l_add_inb[0] = TI_a_reg;
    l_add_ina[1] = I_b_reg; l_add_inb[1] = TI_b_reg;
    l_add_ina[2] = I_c_reg; l_add_inb[2] = TI_c_reg;
    l_add_ina[3] = I_d_reg; l_add_inb[3] = TI_d_reg;
end


Add_12b add_12b_0(.in_a(add_12b_ina[0]), .in_b(add_12b_inb[0]), .out(add_12b_out[0]));
Add_12b add_12b_1(.in_a(add_12b_ina[1]), .in_b(add_12b_inb[1]), .out(add_12b_out[1]));

Add_13b add_13b(.in_a(add_13b_ina), .in_b(add_13b_inb), .out(add_13b_out));

Sorter sorter(.index_in(sort_index_in), .index_out(sort_index_out), .clk(clk));
//Div_3 div_3(.in(div_in), .out(div_out));
Div_3_ver3 div_3(.divident_in(divident_reg), .divisor_in(divisor_reg), .divident_out(divident_out), .divisor_out(divisor_out), .ans_out(div_ans_out));

Abs_sub abs_sub0(.in_a(abs_sub_ina[0]), .in_b(abs_sub_inb[0]), .out(abs_sub_out[0]));
Abs_sub abs_sub1(.in_a(abs_sub_ina[1]), .in_b(abs_sub_inb[1]), .out(abs_sub_out[1]));
Abs_sub abs_sub2(.in_a(abs_sub_ina[2]), .in_b(abs_sub_inb[2]), .out(abs_sub_out[2]));
Abs_sub abs_sub3(.in_a(abs_sub_ina[3]), .in_b(abs_sub_inb[3]), .out(abs_sub_out[3]));

Limit_add l_add0(.in_a(l_add_ina[0]), .in_b(l_add_inb[0]), .out(l_add_out[0]), .out_of_bound(out_of_bound[0]));
Limit_add l_add1(.in_a(l_add_ina[1]), .in_b(l_add_inb[1]), .out(l_add_out[1]), .out_of_bound(out_of_bound[1]));
Limit_add l_add2(.in_a(l_add_ina[2]), .in_b(l_add_inb[2]), .out(l_add_out[2]), .out_of_bound(out_of_bound[2]));
Limit_add l_add3(.in_a(l_add_ina[3]), .in_b(l_add_inb[3]), .out(l_add_out[3]), .out_of_bound(out_of_bound[3]));

endmodule

module Add_12b(in_a, in_b, out);
    input logic [11:0] in_a, in_b;
    output logic [12:0] out;
    assign out = in_a + in_b;
endmodule

module Add_13b(in_a, in_b, out);
    input logic [12:0] in_a, in_b;
    output logic [13:0] out;
    assign out = in_a + in_b;
endmodule

module Sorter(index_in, index_out, clk);
    input Index index_in [0:3]; 
    input clk;
    output Index index_out [0:3];
    Index tmp1, tmp2, tmp3, tmp4, tmp5, tmp6;
    always_ff @(posedge clk) begin
        tmp1 <= (index_in[0] > index_in[1]) ? index_in[0] : index_in[1];
        tmp2 <= (index_in[0] > index_in[1]) ? index_in[1] : index_in[0];
        tmp3 <= (index_in[2] > index_in[3]) ? index_in[2] : index_in[3];
        tmp4 <= (index_in[2] > index_in[3]) ? index_in[3] : index_in[2];
        {index_out[0], tmp5} <= (tmp1 > tmp3) ? {tmp1, tmp3} : {tmp3, tmp1};
        {index_out[3], tmp6} <= (tmp2 > tmp4) ? {tmp4, tmp2} : {tmp2, tmp4};
    end
    always_comb begin
        {index_out[1], index_out[2]} = (tmp5 > tmp6) ? {tmp5, tmp6} : {tmp6, tmp5};
    end
endmodule

module Div_3(in, out);
    input logic [13:0] in;
    output logic [11:0] out;
    assign out = in / 2'd3;
endmodule

module Div_3_ver2(in, out);
    input logic [13:0] in;
    output logic [11:0] out;
    parameter RECIPROCAL = 14'd5461;  // Scaled reciprocal of 3
    wire [25:0] product;
    assign product = in * RECIPROCAL; // Multiply input by reciprocal
    assign out = product[25:14];     // Right-shift to scale back

endmodule

module Div_3_ver3(divisor_in, divident_in, divisor_out, divident_out, ans_out);
    input logic [13:0] divident_in;
    input logic [12:0] divisor_in;
    output logic [13:0] divident_out;
    output logic [12:0] divisor_out;
    output logic ans_out;
    always_comb begin
        if(divident_in >= divisor_in) begin
            divident_out = divident_in - divisor_in;
            ans_out = 1;
        end
        else begin
            divident_out = divident_in;
            ans_out = 0;
        end
        divisor_out = divisor_in >> 1;
    end
endmodule

module Abs_sub(in_a, in_b, out);
    input Index in_a, in_b;
    output Index out;
    assign out = (in_a > in_b) ? in_a - in_b : in_b - in_a;
endmodule

module Limit_add(in_a, in_b, out, out_of_bound);
    input Index in_a;
    input logic signed [11:0] in_b;
    output logic [11:0] out;
    output logic out_of_bound;
    logic signed [13:0] res;
    logic signed [12:0] tmp_a;
    always_comb begin 
        tmp_a = {0, in_a};
        res = tmp_a + in_b;
        if(res > $signed('d4095)) begin
            out = 'd4095;
            out_of_bound = 1;
        end
        else if(res < $signed(0)) begin
            out = 0;
            out_of_bound = 1;
        end
        else begin
            out = res;
            out_of_bound = 0;
        end
    end
endmodule