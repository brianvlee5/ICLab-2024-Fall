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

//synopsys translate_off
`include "/usr/cad/synopsys/synthesis/cur/dw/sim_ver/DW_fp_sum3.v"
`include "/usr/cad/synopsys/synthesis/cur/dw/sim_ver/DW_fp_sum4.v"
`include "/usr/cad/synopsys/synthesis/cur/dw/sim_ver/DW_fp_exp.v"
`include "/usr/cad/synopsys/synthesis/cur/dw/sim_ver/DW_fp_add.v"
`include "/usr/cad/synopsys/synthesis/cur/dw/sim_ver/DW_fp_div.v"
`include "/usr/cad/synopsys/synthesis/cur/dw/sim_ver/DW_fp_sub.v"
`include "/usr/cad/synopsys/synthesis/cur/dw/sim_ver/DW_fp_cmp.v"
`include "/usr/cad/synopsys/synthesis/cur/dw/sim_ver/DW_fp_recip.v"
`include "/usr/cad/synopsys/synthesis/cur/dw/sim_ver/DW_fp_mult.v"
//synopsys translate_on

module CNN(
    //Input Port
    clk,
    rst_n,
    in_valid,
    Img,
    Kernel_ch1,
    Kernel_ch2,
	Weight,
    Opt,

    //Output Port
    out_valid,
    out
    );


//---------------------------------------------------------------------
//   PARAMETER
//---------------------------------------------------------------------

// IEEE floating point parameter
parameter inst_sig_width = 23;
parameter inst_exp_width = 8;
parameter inst_ieee_compliance = 0;
parameter inst_arch_type = 0;
parameter inst_arch = 0;
parameter inst_faithful_round = 0;

parameter IDLE = 2'd0;
parameter CALCULATE = 2'd1;
parameter OUT = 2'd2;

input rst_n, clk, in_valid;
input [inst_sig_width+inst_exp_width:0] Img, Kernel_ch1, Kernel_ch2, Weight;
input Opt;

output reg	out_valid;
output reg [inst_sig_width+inst_exp_width:0] out;


//---------------------------------------------------------------------
//   Reg & Wires
//---------------------------------------------------------------------

reg [1:0] current_state, next_state;
reg [6:0] round_cntr;

reg opt_reg;
reg [31:0] img_reg [0:4][0:4];
reg [31:0] img_padded [0:6][0:6];
reg [31:0] kernel1_reg_1 [0:1][0:1];
reg [31:0] kernel1_reg_2 [0:1][0:1];
reg [31:0] kernel1_reg_3 [0:1][0:1];
reg [31:0] kernel2_reg_1 [0:1][0:1];
reg [31:0] kernel2_reg_2 [0:1][0:1];
reg [31:0] kernel2_reg_3 [0:1][0:1];
reg [31:0] conv_res1_reg [0:5][0:5];
reg [31:0] conv_res2_reg [0:5][0:5];
reg [31:0] conv_res1_fin_reg [0:5][0:5];
reg [31:0] conv_res2_fin_reg [0:5][0:5];
reg [31:0] max_pool1_reg [0:1][0:1];
reg [31:0] max_pool2_reg [0:1][0:1];
reg [31:0] weight_reg [0:2][0:7];
reg [31:0] activated [0:8];
reg [31:0] fullcon_reg [0:2];
reg [31:0] conv_mult_res_reg_ch1 [0:7];
reg [31:0] conv_mult_res_reg_ch2 [0:7];
reg [31:0] fc_mult_res_reg_ch1 [0:7];
reg [31:0] fc_mult_res_reg_ch2 [0:7];

reg out_valid_comb;
reg [31:0] out_comb;

reg [31:0] mult_ina_ch1 [0:7];
reg [31:0] mult_ina_ch2 [0:7];
reg [31:0] mult_inb_ch1 [0:7];
reg [31:0] mult_out_ch1 [0:7];
reg [31:0] mult_inb_ch2 [0:7];
reg [31:0] mult_out_ch2 [0:7];
//reg [31:0] sum3_out_ch1 [0:3];
//reg [31:0] sum3_out_ch2 [0:3];
//reg [31:0] sum3_ina_ch1 [0:3];
//reg [31:0] sum3_ina_ch2 [0:3];
//reg [31:0] sum3_inb_ch1 [0:3];
//reg [31:0] sum3_inb_ch2 [0:3];
//reg [31:0] sum3_inc_ch1 [0:3];
//reg [31:0] sum3_inc_ch2 [0:3];

reg [31:0] sum4_ina_ch1 [0:1];
reg [31:0] sum4_inb_ch1 [0:1];
reg [31:0] sum4_inc_ch1 [0:1];
reg [31:0] sum4_ind_ch1 [0:1];
reg [31:0] sum4_out_ch1 [0:1];
reg [31:0] sum4_ina_ch2 [0:1];
reg [31:0] sum4_inb_ch2 [0:1];
reg [31:0] sum4_inc_ch2 [0:1];
reg [31:0] sum4_ind_ch2 [0:1];
reg [31:0] sum4_out_ch2 [0:1];

reg [31:0] add_ina_ch1 [0:1];
reg [31:0] add_inb_ch1 [0:1];
reg [31:0] add_out_ch1 [0:1];

reg [31:0] recip_exp_in_ch1;
reg [31:0] recip_exp_out_ch1;
reg [31:0] recip_add_in_ch1;
reg [31:0] recip_add_out_ch1;
reg [31:0] mult_act_ina_ch1;
reg [31:0] mult_act_inb_ch1;
reg [31:0] mult_act_out_ch1;
reg [31:0] sub_ina_ch1;
reg [31:0] sub_inb_ch1;
reg [31:0] sub_out_ch1;
reg [31:0] exp_in_ch1;
reg [31:0] exp_out_ch1;

reg [31:0] add_ina_ch2 [0:1];
reg [31:0] add_inb_ch2 [0:1];
reg [31:0] add_out_ch2 [0:1];
reg [31:0] recip_exp_in_ch2;
reg [31:0] recip_exp_out_ch2;
reg [31:0] recip_add_in_ch2;
reg [31:0] recip_add_out_ch2;
reg [31:0] mult_act_ina_ch2;
reg [31:0] mult_act_inb_ch2;
reg [31:0] mult_act_out_ch2;
reg [31:0] sub_ina_ch2;
reg [31:0] sub_inb_ch2;
reg [31:0] sub_out_ch2;
reg [31:0] exp_in_ch2;
reg [31:0] exp_out_ch2;
reg [31:0] exp_in_ch3;
reg [31:0] exp_out_ch3;

reg [31:0] add_act_ina_ch1;
reg [31:0] add_act_inb_ch1;
reg [31:0] add_act_out_ch1;
reg [31:0] add_act_ina_ch2;
reg [31:0] add_act_inb_ch2;
reg [31:0] add_act_out_ch2;

reg [31:0] div_ina_ch1;
reg [31:0] div_inb_ch1;
reg [31:0] div_out_ch1;
reg [31:0] div_ina_ch2;
reg [31:0] div_inb_ch2;
reg [31:0] div_out_ch2;

reg [31:0] softmax_denom_reg;

reg [31:0] activate_res_reg_ch1[0:1][0:1];
reg [31:0] activate_res_reg_ch2[0:1][0:1];


reg[31:0] fc_exp_ch1_reg;
reg[31:0] fc_exp_ch2_reg;
reg[31:0] fc_exp_ch3_reg;

//---------------------------------------------------------------------
// IPs
//---------------------------------------------------------------------


//---------------------------------------------------------------------
// Design
//---------------------------------------------------------------------

//=====================================================================
//                     State & counter
//=====================================================================

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        current_state <= IDLE;
    else
        current_state <= next_state;
end

always @(*) begin
    case(current_state)
        IDLE: begin
            if(in_valid)
                next_state = CALCULATE;
            else
                next_state = IDLE;
        end
        CALCULATE: begin
            if(round_cntr >= 86)
                next_state = IDLE;
            else
                next_state = CALCULATE;
        end
        //OUT: begin
        //    next_state = IDLE;
        //end
        default: begin
            next_state = IDLE;
        end
    endcase
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        round_cntr <= 0;
    else begin
        case(current_state)
            IDLE: begin
                if(in_valid)
                    round_cntr <= round_cntr + 1;
                else
                    round_cntr <= 0;
            end
            CALCULATE: round_cntr <= round_cntr + 1;
            OUT: round_cntr <= round_cntr + 1;
            default: round_cntr <= 0;
        endcase 
    end
end

//=====================================================================
//                     Input
//=====================================================================

//img
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<5; i+=1) begin
            for(integer j=0; j<5; j+=1) begin
                img_reg[i][j] <= 0;
            end
        end
    end
    else begin
        if(in_valid || current_state == CALCULATE) begin
            case(round_cntr)
                0, 25, 50: img_reg[0][0] <= Img;
                1, 26, 51: img_reg[0][1] <= Img;
                2, 27, 52: img_reg[0][2] <= Img;
                3, 28, 53: img_reg[0][3] <= Img;
                4, 29, 54: img_reg[0][4] <= Img;
                5, 30, 55: img_reg[1][0] <= Img;
                6, 31, 56: img_reg[1][1] <= Img;
                7, 32, 57: img_reg[1][2] <= Img;
                8, 33, 58: img_reg[1][3] <= Img;
                9, 34, 59: img_reg[1][4] <= Img;
                10, 35, 60: img_reg[2][0] <= Img;
                11, 36, 61: img_reg[2][1] <= Img;
                12, 37, 62: img_reg[2][2] <= Img;
                13, 38, 63: img_reg[2][3] <= Img;
                14, 39, 64: img_reg[2][4] <= Img;
                15, 40, 65: img_reg[3][0] <= Img;
                16, 41, 66: img_reg[3][1] <= Img;
                17, 42, 67: img_reg[3][2] <= Img;
                18, 43, 68: img_reg[3][3] <= Img;
                19, 44, 69: img_reg[3][4] <= Img;
                20, 45, 70: img_reg[4][0] <= Img;
                21, 46, 71: img_reg[4][1] <= Img;
                22, 47, 72: img_reg[4][2] <= Img;
                23, 48, 73: img_reg[4][3] <= Img;
                24, 49, 74: img_reg[4][4] <= Img;
                default: begin
                    for(integer i=0; i<5; i+=1) begin
                        for(integer j=0; j<5; j+=1) begin
                            img_reg[i][j] <= img_reg[i][j];
                        end
                    end
                end
            endcase
        end
        else begin
            for(integer i=0; i<5; i+=1) begin
                for(integer j=0; j<5; j+=1) begin
                    img_reg[i][j] <= 0;
                end
            end
        end
        //case(current_state) 
        //    IDLE: begin
        //        for(integer i=0; i<5; i+=1) begin
        //            for(integer j=0; j<5; j+=1) begin
        //                img_reg[i][j] <= 0;
        //            end
        //        end
        //    end
        //    CALCULATE: begin
        //        case(round_cntr)
        //            0, 25, 50: img_reg[0][0] <= Img;
        //            1, 26, 51: img_reg[0][1] <= Img;
        //            2, 27, 52: img_reg[0][2] <= Img;
        //            3, 28, 53: img_reg[0][3] <= Img;
        //            4, 29, 54: img_reg[0][4] <= Img;
        //            5, 30, 55: img_reg[1][0] <= Img;
        //            6, 31, 56: img_reg[1][1] <= Img;
        //            7, 32, 57: img_reg[1][2] <= Img;
        //            8, 33, 58: img_reg[1][3] <= Img;
        //            9, 34, 59: img_reg[1][4] <= Img;
        //            10, 35, 60: img_reg[2][0] <= Img;
        //            11, 36, 61: img_reg[2][1] <= Img;
        //            12, 37, 62: img_reg[2][2] <= Img;
        //            13, 38, 63: img_reg[2][3] <= Img;
        //            14, 39, 64: img_reg[2][4] <= Img;
        //            15, 40, 65: img_reg[3][0] <= Img;
        //            16, 41, 66: img_reg[3][1] <= Img;
        //            17, 42, 67: img_reg[3][2] <= Img;
        //            18, 43, 68: img_reg[3][3] <= Img;
        //            19, 44, 69: img_reg[3][4] <= Img;
        //            20, 45, 70: img_reg[4][0] <= Img;
        //            21, 46, 71: img_reg[4][1] <= Img;
        //            22, 47, 72: img_reg[4][2] <= Img;
        //            23, 48, 73: img_reg[4][3] <= Img;
        //            24, 49, 74: img_reg[4][4] <= Img;
        //            default: begin
        //                for(integer i=0; i<5; i+=1) begin
        //                    for(integer j=0; j<5; j+=1) begin
        //                        img_reg[i][j] <= img_reg[i][j];
        //                    end
        //                end
        //            end
        //        endcase
        //    end
        //    OUT: begin
        //        for(integer i=0; i<5; i+=1) begin
        //            for(integer j=0; j<5; j+=1) begin
        //                img_reg[i][j] <= img_reg[i][j];
        //            end
        //        end
        //    end
        //    default: begin
        //        for(integer i=0; i<5; i+=1) begin
        //            for(integer j=0; j<5; j+=1) begin
        //                img_reg[i][j] <= 32'bx;
        //            end
        //        end
        //    end
        //endcase
    end
end

//kernel1
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<2; i+=1) begin
            for(integer j=0; j<2; j+=1) begin
                kernel1_reg_1[i][j] <= 0;
                kernel1_reg_2[i][j] <= 0;
                kernel1_reg_3[i][j] <= 0;
            end
        end
    end
    else begin
        if(in_valid || current_state == CALCULATE) begin
            case(round_cntr)
                0: kernel1_reg_1[0][0] <= Kernel_ch1;
                1: kernel1_reg_1[0][1] <= Kernel_ch1;
                2: kernel1_reg_1[1][0] <= Kernel_ch1;
                3: kernel1_reg_1[1][1] <= Kernel_ch1;
                4: kernel1_reg_2[0][0] <= Kernel_ch1;
                5: kernel1_reg_2[0][1] <= Kernel_ch1;
                6: kernel1_reg_2[1][0] <= Kernel_ch1;
                7: kernel1_reg_2[1][1] <= Kernel_ch1;
                8: kernel1_reg_3[0][0] <= Kernel_ch1;
                9: kernel1_reg_3[0][1] <= Kernel_ch1;
                10: kernel1_reg_3[1][0] <= Kernel_ch1;
                11: kernel1_reg_3[1][1] <= Kernel_ch1;
                default: begin
                    for(integer i=0; i<2; i+=1) begin
                        for(integer j=0; j<2; j+=1) begin
                            kernel1_reg_1[i][j] <= kernel1_reg_1[i][j];
                            kernel1_reg_2[i][j] <= kernel1_reg_2[i][j];
                            kernel1_reg_3[i][j] <= kernel1_reg_3[i][j];
                        end
                    end
                end
            endcase
        end
        else begin
            for(integer i=0; i<2; i+=1) begin
                for(integer j=0; j<2; j+=1) begin
                    kernel1_reg_1[i][j] <= 0;
                    kernel1_reg_2[i][j] <= 0;
                    kernel1_reg_3[i][j] <= 0;
                end
            end
        end
        //case(current_state)
        //    IDLE: begin
        //        for(integer i=0; i<2; i+=1) begin
        //            for(integer j=0; j<2; j+=1) begin
        //                kernel1_reg_1[i][j] <= 0;
        //                kernel1_reg_2[i][j] <= 0;
        //                kernel1_reg_3[i][j] <= 0;
        //            end
        //        end
        //    end
        //    CALCULATE: begin
        //        case(round_cntr)
        //            0: kernel1_reg_1[0][0] <= Kernel_ch1;
        //            1: kernel1_reg_1[0][1] <= Kernel_ch1;
        //            2: kernel1_reg_1[1][0] <= Kernel_ch1;
        //            3: kernel1_reg_1[1][1] <= Kernel_ch1;
        //            4: kernel1_reg_2[0][0] <= Kernel_ch1;
        //            5: kernel1_reg_2[0][1] <= Kernel_ch1;
        //            6: kernel1_reg_2[1][0] <= Kernel_ch1;
        //            7: kernel1_reg_2[1][1] <= Kernel_ch1;
        //            8: kernel1_reg_3[0][0] <= Kernel_ch1;
        //            9: kernel1_reg_3[0][1] <= Kernel_ch1;
        //            10: kernel1_reg_3[1][0] <= Kernel_ch1;
        //            11: kernel1_reg_3[1][1] <= Kernel_ch1;
        //            default: begin
        //                for(integer i=0; i<2; i+=1) begin
        //                    for(integer j=0; j<2; j+=1) begin
        //                        kernel1_reg_1[i][j] <= kernel1_reg_1[i][j];
        //                        kernel1_reg_2[i][j] <= kernel1_reg_2[i][j];
        //                        kernel1_reg_3[i][j] <= kernel1_reg_3[i][j];
        //                    end
        //                end
        //            end
        //        endcase
        //    end
        //    OUT: begin
        //        for(integer i=0; i<2; i+=1) begin
        //            for(integer j=0; j<2; j+=1) begin
        //                kernel1_reg_1[i][j] <= kernel1_reg_1[i][j];
        //                kernel1_reg_2[i][j] <= kernel1_reg_2[i][j];
        //                kernel1_reg_3[i][j] <= kernel1_reg_3[i][j];
        //            end
        //        end
        //    end
        //    default: begin
        //        for(integer i=0; i<2; i+=1) begin
        //            for(integer j=0; j<2; j+=1) begin
        //                kernel1_reg_1[i][j] <= 32'bx;
        //                kernel1_reg_2[i][j] <= 32'bx;
        //                kernel1_reg_3[i][j] <= 32'bx;
        //            end
        //        end
        //    end
        //endcase
    end
end

//kernel 2
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<2; i+=1) begin
            for(integer j=0; j<2; j+=1) begin
                kernel2_reg_1[i][j] <= 0;
                kernel2_reg_2[i][j] <= 0;
                kernel2_reg_3[i][j] <= 0;
            end
        end
    end
    else begin
        if(in_valid || current_state == CALCULATE) begin
            case(round_cntr)
                0: kernel2_reg_1[0][0] <= Kernel_ch2;
                1: kernel2_reg_1[0][1] <= Kernel_ch2;
                2: kernel2_reg_1[1][0] <= Kernel_ch2;
                3: kernel2_reg_1[1][1] <= Kernel_ch2;
                4: kernel2_reg_2[0][0] <= Kernel_ch2;
                5: kernel2_reg_2[0][1] <= Kernel_ch2;
                6: kernel2_reg_2[1][0] <= Kernel_ch2;
                7: kernel2_reg_2[1][1] <= Kernel_ch2;
                8: kernel2_reg_3[0][0] <= Kernel_ch2;
                9: kernel2_reg_3[0][1] <= Kernel_ch2;
                10: kernel2_reg_3[1][0] <= Kernel_ch2;
                11: kernel2_reg_3[1][1] <= Kernel_ch2;
                default: begin
                    for(integer i=0; i<2; i+=1) begin
                        for(integer j=0; j<2; j+=1) begin
                            kernel2_reg_1[i][j] <= kernel2_reg_1[i][j];
                            kernel2_reg_2[i][j] <= kernel2_reg_2[i][j];
                            kernel2_reg_3[i][j] <= kernel2_reg_3[i][j];
                        end
                    end
                end
            endcase
        end
        else begin
            for(integer i=0; i<2; i+=1) begin
                for(integer j=0; j<2; j+=1) begin
                    kernel2_reg_1[i][j] <= 0;
                    kernel2_reg_2[i][j] <= 0;
                    kernel2_reg_3[i][j] <= 0;
                end
            end
        end
        //case(current_state)
        //    IDLE: begin
        //        for(integer i=0; i<2; i+=1) begin
        //            for(integer j=0; j<2; j+=1) begin
        //                kernel2_reg_1[i][j] <= 0;
        //                kernel2_reg_2[i][j] <= 0;
        //                kernel2_reg_3[i][j] <= 0;
        //            end
        //        end
        //    end
        //    CALCULATE: begin
        //        case(round_cntr)
        //            0: kernel2_reg_1[0][0] <= Kernel_ch2;
        //            1: kernel2_reg_1[0][1] <= Kernel_ch2;
        //            2: kernel2_reg_1[1][0] <= Kernel_ch2;
        //            3: kernel2_reg_1[1][1] <= Kernel_ch2;
        //            4: kernel2_reg_2[0][0] <= Kernel_ch2;
        //            5: kernel2_reg_2[0][1] <= Kernel_ch2;
        //            6: kernel2_reg_2[1][0] <= Kernel_ch2;
        //            7: kernel2_reg_2[1][1] <= Kernel_ch2;
        //            8: kernel2_reg_3[0][0] <= Kernel_ch2;
        //            9: kernel2_reg_3[0][1] <= Kernel_ch2;
        //            10: kernel2_reg_3[1][0] <= Kernel_ch2;
        //            11: kernel2_reg_3[1][1] <= Kernel_ch2;
        //            default: begin
        //                for(integer i=0; i<2; i+=1) begin
        //                    for(integer j=0; j<2; j+=1) begin
        //                        kernel2_reg_1[i][j] <= kernel2_reg_1[i][j];
        //                        kernel2_reg_2[i][j] <= kernel2_reg_2[i][j];
        //                        kernel2_reg_3[i][j] <= kernel2_reg_3[i][j];
        //                    end
        //                end
        //            end
        //        endcase
        //    end
        //    OUT: begin
        //        for(integer i=0; i<2; i+=1) begin
        //            for(integer j=0; j<2; j+=1) begin
        //                kernel2_reg_1[i][j] <= kernel2_reg_1[i][j];
        //                kernel2_reg_2[i][j] <= kernel2_reg_2[i][j];
        //                kernel2_reg_3[i][j] <= kernel2_reg_3[i][j];
        //            end
        //        end
        //    end
        //    default: begin
        //        for(integer i=0; i<2; i+=1) begin
        //            for(integer j=0; j<2; j+=1) begin
        //                kernel2_reg_1[i][j] <= 32'bx;
        //                kernel2_reg_2[i][j] <= 32'bx;
        //                kernel2_reg_3[i][j] <= 32'bx;
        //            end
        //        end
        //    end
        //endcase
    end
end

//weight
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<3; i+=1) begin
            for(integer j=0; j<8; j+=1) begin
                weight_reg[i][j] <= 0;
            end
        end
    end
    else begin
        if(in_valid || current_state == CALCULATE) begin
            case(round_cntr)
                0: weight_reg[0][0] <= Weight;
                1: weight_reg[0][1] <= Weight;
                2: weight_reg[0][2] <= Weight;
                3: weight_reg[0][3] <= Weight;
                4: weight_reg[0][4] <= Weight;
                5: weight_reg[0][5] <= Weight;
                6: weight_reg[0][6] <= Weight;
                7: weight_reg[0][7] <= Weight;
                8: weight_reg[1][0] <= Weight;
                9: weight_reg[1][1] <= Weight;
                10: weight_reg[1][2] <= Weight;
                11: weight_reg[1][3] <= Weight;
                12: weight_reg[1][4] <= Weight;
                13: weight_reg[1][5] <= Weight;
                14: weight_reg[1][6] <= Weight;
                15: weight_reg[1][7] <= Weight;
                16: weight_reg[2][0] <= Weight;
                17: weight_reg[2][1] <= Weight;
                18: weight_reg[2][2] <= Weight;
                19: weight_reg[2][3] <= Weight;
                20: weight_reg[2][4] <= Weight;
                21: weight_reg[2][5] <= Weight;
                22: weight_reg[2][6] <= Weight;
                23: weight_reg[2][7] <= Weight;
                default: begin
                    for(integer i=0; i<3; i+=1) begin
                        for(integer j=0; j<8; j+=1) begin
                            weight_reg[i][j] <= weight_reg[i][j];
                        end
                    end
                end
            endcase
        end
        else begin
            for(integer i=0; i<3; i+=1) begin
                for(integer j=0; j<8; j+=1) begin
                    weight_reg[i][j] <= 0;
                end
            end
        end
        //case(current_state) 
        //    IDLE: begin
        //        for(integer i=0; i<3; i+=1) begin
        //            for(integer j=0; j<8; j+=1) begin
        //                weight_reg[i][j] <= 0;
        //            end
        //        end
        //    end
        //    CALCULATE: begin
        //        case(round_cntr)
        //            0: weight_reg[0][0] <= Weight;
        //            1: weight_reg[0][1] <= Weight;
        //            2: weight_reg[0][2] <= Weight;
        //            3: weight_reg[0][3] <= Weight;
        //            4: weight_reg[0][4] <= Weight;
        //            5: weight_reg[0][5] <= Weight;
        //            6: weight_reg[0][6] <= Weight;
        //            7: weight_reg[0][7] <= Weight;
        //            8: weight_reg[1][0] <= Weight;
        //            9: weight_reg[1][1] <= Weight;
        //            10: weight_reg[1][2] <= Weight;
        //            11: weight_reg[1][3] <= Weight;
        //            12: weight_reg[1][4] <= Weight;
        //            13: weight_reg[1][5] <= Weight;
        //            14: weight_reg[1][6] <= Weight;
        //            15: weight_reg[1][7] <= Weight;
        //            16: weight_reg[2][0] <= Weight;
        //            17: weight_reg[2][1] <= Weight;
        //            18: weight_reg[2][2] <= Weight;
        //            19: weight_reg[2][3] <= Weight;
        //            20: weight_reg[2][4] <= Weight;
        //            21: weight_reg[2][5] <= Weight;
        //            22: weight_reg[2][6] <= Weight;
        //            23: weight_reg[2][7] <= Weight;
        //            default: begin
        //                for(integer i=0; i<3; i+=1) begin
        //                    for(integer j=0; j<8; j+=1) begin
        //                        weight_reg[i][j] <= weight_reg[i][j];
        //                    end
        //                end
        //            end
        //        endcase
        //    end
        //    OUT: begin
        //        for(integer i=0; i<3; i+=1) begin
        //            for(integer j=0; j<8; j+=1) begin
        //                weight_reg[i][j] <= weight_reg[i][j];
        //            end
        //        end
        //    end
        //    default: begin
        //        for(integer i=0; i<3; i+=1) begin
        //            for(integer j=0; j<8; j+=1) begin
        //                weight_reg[i][j] <= 32'bx;
        //            end
        //        end
        //    end
        //endcase
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n)
        opt_reg <= 0;
    else begin
        if(in_valid || current_state == CALCULATE) begin
            if(round_cntr == 0)
                opt_reg <= Opt;
            else 
                opt_reg <= opt_reg;
        end
        else begin
            opt_reg <= 0;
        end
        //case(current_state) 
        //    IDLE: begin
        //        opt_reg <= 0;
        //    end
        //    CALCULATE: begin
        //        if(round_cntr == 0)
        //            opt_reg <= Opt;
        //        else 
        //            opt_reg <= opt_reg;
        //    end
        //    OUT: opt_reg <= opt_reg;
        //    default: opt_reg <= 1'bx;
        //endcase
    end
end

//=====================================================================
//                     Padding
//=====================================================================

always @(*) begin
    if(opt_reg) begin
        for(integer i=0; i<5; i+=1) begin 
            for(integer j=0; j<5; j+=1) begin
                img_padded[1+i][1+j] = img_reg[i][j];
            end
        end
        //pad ring
        img_padded[0][0] = img_reg[0][0];
        img_padded[0][1] = img_reg[0][0];
        img_padded[0][2] = img_reg[0][1];
        img_padded[0][3] = img_reg[0][2];
        img_padded[0][4] = img_reg[0][3];
        img_padded[0][5] = img_reg[0][4];
        img_padded[0][6] = img_reg[0][4];
        img_padded[1][0] = img_reg[0][0];
        img_padded[2][0] = img_reg[1][0];
        img_padded[3][0] = img_reg[2][0];
        img_padded[4][0] = img_reg[3][0];
        img_padded[5][0] = img_reg[4][0];
        img_padded[6][0] = img_reg[4][0];
        img_padded[6][1] = img_reg[4][0];
        img_padded[6][2] = img_reg[4][1];
        img_padded[6][3] = img_reg[4][2];
        img_padded[6][4] = img_reg[4][3];
        img_padded[6][5] = img_reg[4][4];
        img_padded[6][6] = img_reg[4][4];
        img_padded[1][6] = img_reg[0][4];
        img_padded[2][6] = img_reg[1][4];
        img_padded[3][6] = img_reg[2][4];
        img_padded[4][6] = img_reg[3][4];
        img_padded[5][6] = img_reg[4][4];
        img_padded[6][6] = img_reg[4][4];
    end
    else begin
        for(integer i=0; i<7; i+=1) begin 
            for(integer j=0; j<7; j+=1) begin
                if(i == 0 || i == 6 || j == 0 || j == 6)
                    img_padded[i][j] = 0;
                else
                    img_padded[i][j] = img_reg[i-1][j-1];
            end
        end
    end
end

//=====================================================================
//                     Convolution
//=====================================================================

//mult ina for img
always @(*) begin
    case(round_cntr) 
        9, 34, 59: begin
            mult_ina_ch1[0] = img_padded[0][0];
            mult_ina_ch1[1] = img_padded[0][1];
            mult_ina_ch1[2] = img_padded[1][0];
            mult_ina_ch1[3] = img_padded[1][1];
            mult_ina_ch1[4] = img_padded[0][1];
            mult_ina_ch1[5] = img_padded[0][2];
            mult_ina_ch1[6] = img_padded[1][1];
            mult_ina_ch1[7] = img_padded[1][2];
            mult_ina_ch2[0] = img_padded[0][0];
            mult_ina_ch2[1] = img_padded[0][1];
            mult_ina_ch2[2] = img_padded[1][0];
            mult_ina_ch2[3] = img_padded[1][1];
            mult_ina_ch2[4] = img_padded[0][1];
            mult_ina_ch2[5] = img_padded[0][2];
            mult_ina_ch2[6] = img_padded[1][1];
            mult_ina_ch2[7] = img_padded[1][2];
        end
        10, 35, 60: begin
            mult_ina_ch1[0] = img_padded[0][2];
            mult_ina_ch1[1] = img_padded[0][3];
            mult_ina_ch1[2] = img_padded[1][2];
            mult_ina_ch1[3] = img_padded[1][3];
            mult_ina_ch1[4] = img_padded[0][3];
            mult_ina_ch1[5] = img_padded[0][4];
            mult_ina_ch1[6] = img_padded[1][3];
            mult_ina_ch1[7] = img_padded[1][4];
            mult_ina_ch2[0] = img_padded[0][2];
            mult_ina_ch2[1] = img_padded[0][3];
            mult_ina_ch2[2] = img_padded[1][2];
            mult_ina_ch2[3] = img_padded[1][3];
            mult_ina_ch2[4] = img_padded[0][3];
            mult_ina_ch2[5] = img_padded[0][4];
            mult_ina_ch2[6] = img_padded[1][3];
            mult_ina_ch2[7] = img_padded[1][4];
        end
        11, 36, 61: begin
            mult_ina_ch1[0] = img_padded[0][4];
            mult_ina_ch1[1] = img_padded[0][5];
            mult_ina_ch1[2] = img_padded[1][4];
            mult_ina_ch1[3] = img_padded[1][5];
            mult_ina_ch1[4] = img_padded[0][5];
            mult_ina_ch1[5] = img_padded[0][6];
            mult_ina_ch1[6] = img_padded[1][5];
            mult_ina_ch1[7] = img_padded[1][6];
            mult_ina_ch2[0] = img_padded[0][4];
            mult_ina_ch2[1] = img_padded[0][5];
            mult_ina_ch2[2] = img_padded[1][4];
            mult_ina_ch2[3] = img_padded[1][5];
            mult_ina_ch2[4] = img_padded[0][5];
            mult_ina_ch2[5] = img_padded[0][6];
            mult_ina_ch2[6] = img_padded[1][5];
            mult_ina_ch2[7] = img_padded[1][6];
        end
        12, 37, 62: begin
            mult_ina_ch1[0] = img_padded[1][0];
            mult_ina_ch1[1] = img_padded[1][1];
            mult_ina_ch1[2] = img_padded[2][0];
            mult_ina_ch1[3] = img_padded[2][1];
            mult_ina_ch1[4] = img_padded[1][1];
            mult_ina_ch1[5] = img_padded[1][2];
            mult_ina_ch1[6] = img_padded[2][1];
            mult_ina_ch1[7] = img_padded[2][2];
            mult_ina_ch2[0] = img_padded[1][0];
            mult_ina_ch2[1] = img_padded[1][1];
            mult_ina_ch2[2] = img_padded[2][0];
            mult_ina_ch2[3] = img_padded[2][1];
            mult_ina_ch2[4] = img_padded[1][1];
            mult_ina_ch2[5] = img_padded[1][2];
            mult_ina_ch2[6] = img_padded[2][1];
            mult_ina_ch2[7] = img_padded[2][2];
        end
        13, 38, 63: begin
            mult_ina_ch1[0] = img_padded[1][2];
            mult_ina_ch1[1] = img_padded[1][3];
            mult_ina_ch1[2] = img_padded[2][2];
            mult_ina_ch1[3] = img_padded[2][3];
            mult_ina_ch1[4] = img_padded[1][3];
            mult_ina_ch1[5] = img_padded[1][4];
            mult_ina_ch1[6] = img_padded[2][3];
            mult_ina_ch1[7] = img_padded[2][4];
            mult_ina_ch2[0] = img_padded[1][2];
            mult_ina_ch2[1] = img_padded[1][3];
            mult_ina_ch2[2] = img_padded[2][2];
            mult_ina_ch2[3] = img_padded[2][3];
            mult_ina_ch2[4] = img_padded[1][3];
            mult_ina_ch2[5] = img_padded[1][4];
            mult_ina_ch2[6] = img_padded[2][3];
            mult_ina_ch2[7] = img_padded[2][4];
        end
        14, 39, 64: begin
            mult_ina_ch1[0] = img_padded[1][4];
            mult_ina_ch1[1] = img_padded[1][5];
            mult_ina_ch1[2] = img_padded[2][4];
            mult_ina_ch1[3] = img_padded[2][5];
            mult_ina_ch1[4] = img_padded[1][5];
            mult_ina_ch1[5] = img_padded[1][6];
            mult_ina_ch1[6] = img_padded[2][5];
            mult_ina_ch1[7] = img_padded[2][6];
            mult_ina_ch2[0] = img_padded[1][4];
            mult_ina_ch2[1] = img_padded[1][5];
            mult_ina_ch2[2] = img_padded[2][4];
            mult_ina_ch2[3] = img_padded[2][5];
            mult_ina_ch2[4] = img_padded[1][5];
            mult_ina_ch2[5] = img_padded[1][6];
            mult_ina_ch2[6] = img_padded[2][5];
            mult_ina_ch2[7] = img_padded[2][6];
        end
        15, 40, 65: begin
            mult_ina_ch1[0] = img_padded[2][0];
            mult_ina_ch1[1] = img_padded[2][1];
            mult_ina_ch1[2] = img_padded[3][0];
            mult_ina_ch1[3] = img_padded[3][1];
            mult_ina_ch1[4] = img_padded[2][1];
            mult_ina_ch1[5] = img_padded[2][2];
            mult_ina_ch1[6] = img_padded[3][1];
            mult_ina_ch1[7] = img_padded[3][2];
            mult_ina_ch2[0] = img_padded[2][0];
            mult_ina_ch2[1] = img_padded[2][1];
            mult_ina_ch2[2] = img_padded[3][0];
            mult_ina_ch2[3] = img_padded[3][1];
            mult_ina_ch2[4] = img_padded[2][1];
            mult_ina_ch2[5] = img_padded[2][2];
            mult_ina_ch2[6] = img_padded[3][1];
            mult_ina_ch2[7] = img_padded[3][2];
        end
        16, 41, 66: begin
            mult_ina_ch1[0] = img_padded[2][2];
            mult_ina_ch1[1] = img_padded[2][3];
            mult_ina_ch1[2] = img_padded[3][2];
            mult_ina_ch1[3] = img_padded[3][3];
            mult_ina_ch1[4] = img_padded[2][3];
            mult_ina_ch1[5] = img_padded[2][4];
            mult_ina_ch1[6] = img_padded[3][3];
            mult_ina_ch1[7] = img_padded[3][4];
            mult_ina_ch2[0] = img_padded[2][2];
            mult_ina_ch2[1] = img_padded[2][3];
            mult_ina_ch2[2] = img_padded[3][2];
            mult_ina_ch2[3] = img_padded[3][3];
            mult_ina_ch2[4] = img_padded[2][3];
            mult_ina_ch2[5] = img_padded[2][4];
            mult_ina_ch2[6] = img_padded[3][3];
            mult_ina_ch2[7] = img_padded[3][4];
        end
        17, 42, 67: begin
            mult_ina_ch1[0] = img_padded[2][4];
            mult_ina_ch1[1] = img_padded[2][5];
            mult_ina_ch1[2] = img_padded[3][4];
            mult_ina_ch1[3] = img_padded[3][5];
            mult_ina_ch1[4] = img_padded[2][5];
            mult_ina_ch1[5] = img_padded[2][6];
            mult_ina_ch1[6] = img_padded[3][5];
            mult_ina_ch1[7] = img_padded[3][6];
            mult_ina_ch2[0] = img_padded[2][4];
            mult_ina_ch2[1] = img_padded[2][5];
            mult_ina_ch2[2] = img_padded[3][4];
            mult_ina_ch2[3] = img_padded[3][5];
            mult_ina_ch2[4] = img_padded[2][5];
            mult_ina_ch2[5] = img_padded[2][6];
            mult_ina_ch2[6] = img_padded[3][5];
            mult_ina_ch2[7] = img_padded[3][6];
        end
        18, 43, 68: begin
            mult_ina_ch1[0] = img_padded[3][0];
            mult_ina_ch1[1] = img_padded[3][1];
            mult_ina_ch1[2] = img_padded[4][0];
            mult_ina_ch1[3] = img_padded[4][1];
            mult_ina_ch1[4] = img_padded[3][1];
            mult_ina_ch1[5] = img_padded[3][2];
            mult_ina_ch1[6] = img_padded[4][1];
            mult_ina_ch1[7] = img_padded[4][2];
            mult_ina_ch2[0] = img_padded[3][0];
            mult_ina_ch2[1] = img_padded[3][1];
            mult_ina_ch2[2] = img_padded[4][0];
            mult_ina_ch2[3] = img_padded[4][1];
            mult_ina_ch2[4] = img_padded[3][1];
            mult_ina_ch2[5] = img_padded[3][2];
            mult_ina_ch2[6] = img_padded[4][1];
            mult_ina_ch2[7] = img_padded[4][2];
        end
        19, 44, 69: begin
            mult_ina_ch1[0] = img_padded[3][2];
            mult_ina_ch1[1] = img_padded[3][3];
            mult_ina_ch1[2] = img_padded[4][2];
            mult_ina_ch1[3] = img_padded[4][3];
            mult_ina_ch1[4] = img_padded[3][3];
            mult_ina_ch1[5] = img_padded[3][4];
            mult_ina_ch1[6] = img_padded[4][3];
            mult_ina_ch1[7] = img_padded[4][4];
            mult_ina_ch2[0] = img_padded[3][2];
            mult_ina_ch2[1] = img_padded[3][3];
            mult_ina_ch2[2] = img_padded[4][2];
            mult_ina_ch2[3] = img_padded[4][3];
            mult_ina_ch2[4] = img_padded[3][3];
            mult_ina_ch2[5] = img_padded[3][4];
            mult_ina_ch2[6] = img_padded[4][3];
            mult_ina_ch2[7] = img_padded[4][4];
        end
        20, 45, 70: begin
            mult_ina_ch1[0] = img_padded[3][4];
            mult_ina_ch1[1] = img_padded[3][5];
            mult_ina_ch1[2] = img_padded[4][4];
            mult_ina_ch1[3] = img_padded[4][5];
            mult_ina_ch1[4] = img_padded[3][5];
            mult_ina_ch1[5] = img_padded[3][6];
            mult_ina_ch1[6] = img_padded[4][5];
            mult_ina_ch1[7] = img_padded[4][6];
            mult_ina_ch2[0] = img_padded[3][4];
            mult_ina_ch2[1] = img_padded[3][5];
            mult_ina_ch2[2] = img_padded[4][4];
            mult_ina_ch2[3] = img_padded[4][5];
            mult_ina_ch2[4] = img_padded[3][5];
            mult_ina_ch2[5] = img_padded[3][6];
            mult_ina_ch2[6] = img_padded[4][5];
            mult_ina_ch2[7] = img_padded[4][6];
        end
        21, 46, 71: begin
            mult_ina_ch1[0] = img_padded[4][0];
            mult_ina_ch1[1] = img_padded[4][1];
            mult_ina_ch1[2] = img_padded[5][0];
            mult_ina_ch1[3] = img_padded[5][1];
            mult_ina_ch1[4] = img_padded[5][0];
            mult_ina_ch1[5] = img_padded[5][1];
            mult_ina_ch1[6] = img_padded[6][0];
            mult_ina_ch1[7] = img_padded[6][1];
            mult_ina_ch2[0] = img_padded[4][0];
            mult_ina_ch2[1] = img_padded[4][1];
            mult_ina_ch2[2] = img_padded[5][0];
            mult_ina_ch2[3] = img_padded[5][1];
            mult_ina_ch2[4] = img_padded[5][0];
            mult_ina_ch2[5] = img_padded[5][1];
            mult_ina_ch2[6] = img_padded[6][0];
            mult_ina_ch2[7] = img_padded[6][1];
        end
        22, 47, 72: begin
            mult_ina_ch1[0] = img_padded[4][1];
            mult_ina_ch1[1] = img_padded[4][2];
            mult_ina_ch1[2] = img_padded[5][1];
            mult_ina_ch1[3] = img_padded[5][2];
            mult_ina_ch1[4] = img_padded[5][1];
            mult_ina_ch1[5] = img_padded[5][2];
            mult_ina_ch1[6] = img_padded[6][1];
            mult_ina_ch1[7] = img_padded[6][2];
            mult_ina_ch2[0] = img_padded[4][1];
            mult_ina_ch2[1] = img_padded[4][2];
            mult_ina_ch2[2] = img_padded[5][1];
            mult_ina_ch2[3] = img_padded[5][2];
            mult_ina_ch2[4] = img_padded[5][1];
            mult_ina_ch2[5] = img_padded[5][2];
            mult_ina_ch2[6] = img_padded[6][1];
            mult_ina_ch2[7] = img_padded[6][2];
        end
        23, 48, 73: begin
            mult_ina_ch1[0] = img_padded[4][2];
            mult_ina_ch1[1] = img_padded[4][3];
            mult_ina_ch1[2] = img_padded[5][2];
            mult_ina_ch1[3] = img_padded[5][3];
            mult_ina_ch1[4] = img_padded[5][2];
            mult_ina_ch1[5] = img_padded[5][3];
            mult_ina_ch1[6] = img_padded[6][2];
            mult_ina_ch1[7] = img_padded[6][3];
            mult_ina_ch2[0] = img_padded[4][2];
            mult_ina_ch2[1] = img_padded[4][3];
            mult_ina_ch2[2] = img_padded[5][2];
            mult_ina_ch2[3] = img_padded[5][3];
            mult_ina_ch2[4] = img_padded[5][2];
            mult_ina_ch2[5] = img_padded[5][3];
            mult_ina_ch2[6] = img_padded[6][2];
            mult_ina_ch2[7] = img_padded[6][3];
        end
        24, 49, 74: begin
            mult_ina_ch1[0] = img_padded[4][3];
            mult_ina_ch1[1] = img_padded[4][4];
            mult_ina_ch1[2] = img_padded[5][3];
            mult_ina_ch1[3] = img_padded[5][4];
            mult_ina_ch1[4] = img_padded[5][3];
            mult_ina_ch1[5] = img_padded[5][4];
            mult_ina_ch1[6] = img_padded[6][3];
            mult_ina_ch1[7] = img_padded[6][4];
            mult_ina_ch2[0] = img_padded[4][3];
            mult_ina_ch2[1] = img_padded[4][4];
            mult_ina_ch2[2] = img_padded[5][3];
            mult_ina_ch2[3] = img_padded[5][4];
            mult_ina_ch2[4] = img_padded[5][3];
            mult_ina_ch2[5] = img_padded[5][4];
            mult_ina_ch2[6] = img_padded[6][3];
            mult_ina_ch2[7] = img_padded[6][4];
        end
        25, 50, 75: begin
            mult_ina_ch1[0] = img_padded[4][4];
            mult_ina_ch1[1] = img_padded[4][5];
            mult_ina_ch1[2] = img_padded[5][4];
            mult_ina_ch1[3] = img_padded[5][5];
            mult_ina_ch1[4] = img_padded[5][4];
            mult_ina_ch1[5] = img_padded[5][5];
            mult_ina_ch1[6] = img_padded[6][4];
            mult_ina_ch1[7] = img_padded[6][5];
            mult_ina_ch2[0] = img_padded[4][4];
            mult_ina_ch2[1] = img_padded[4][5];
            mult_ina_ch2[2] = img_padded[5][4];
            mult_ina_ch2[3] = img_padded[5][5];
            mult_ina_ch2[4] = img_padded[5][4];
            mult_ina_ch2[5] = img_padded[5][5];
            mult_ina_ch2[6] = img_padded[6][4];
            mult_ina_ch2[7] = img_padded[6][5];
        end
        26, 51, 76: begin
            mult_ina_ch1[0] = img_padded[4][5];
            mult_ina_ch1[1] = img_padded[4][6];
            mult_ina_ch1[2] = img_padded[5][5];
            mult_ina_ch1[3] = img_padded[5][6];
            mult_ina_ch1[4] = img_padded[5][5];
            mult_ina_ch1[5] = img_padded[5][6];
            mult_ina_ch1[6] = img_padded[6][5];
            mult_ina_ch1[7] = img_padded[6][6];
            mult_ina_ch2[0] = img_padded[4][5];
            mult_ina_ch2[1] = img_padded[4][6];
            mult_ina_ch2[2] = img_padded[5][5];
            mult_ina_ch2[3] = img_padded[5][6];
            mult_ina_ch2[4] = img_padded[5][5];
            mult_ina_ch2[5] = img_padded[5][6];
            mult_ina_ch2[6] = img_padded[6][5];
            mult_ina_ch2[7] = img_padded[6][6];
        end
        78: begin
            mult_ina_ch1[0] = activate_res_reg_ch1[0][0];
            mult_ina_ch1[1] = activate_res_reg_ch1[0][1];
            mult_ina_ch1[2] = activate_res_reg_ch2[0][0];
            mult_ina_ch1[3] = activate_res_reg_ch2[0][1];
            mult_ina_ch1[4] = activate_res_reg_ch1[0][0];
            mult_ina_ch1[5] = activate_res_reg_ch1[0][1];
            mult_ina_ch1[6] = activate_res_reg_ch2[0][0];
            mult_ina_ch1[7] = activate_res_reg_ch2[0][1];
            mult_ina_ch2[0] = activate_res_reg_ch1[0][0];
            mult_ina_ch2[1] = activate_res_reg_ch1[0][1];
            mult_ina_ch2[2] = activate_res_reg_ch2[0][0];
            mult_ina_ch2[3] = activate_res_reg_ch2[0][1];
            mult_ina_ch2[4] = 0;
            mult_ina_ch2[5] = 0;
            mult_ina_ch2[6] = 0;
            mult_ina_ch2[7] = 0;
        end
        79: begin
            mult_ina_ch1[0] = activate_res_reg_ch1[1][0];
            mult_ina_ch1[1] = activate_res_reg_ch2[1][0];
            mult_ina_ch1[2] = activate_res_reg_ch1[1][0];
            mult_ina_ch1[3] = activate_res_reg_ch2[1][0];
            mult_ina_ch1[4] = activate_res_reg_ch1[1][0];
            mult_ina_ch1[5] = activate_res_reg_ch2[1][0];
            mult_ina_ch1[6] = 0;
            mult_ina_ch1[7] = 0;
            mult_ina_ch2[0] = 0;
            mult_ina_ch2[1] = 0;
            mult_ina_ch2[2] = 0;
            mult_ina_ch2[3] = 0;
            mult_ina_ch2[4] = 0;
            mult_ina_ch2[5] = 0;
            mult_ina_ch2[6] = 0;
            mult_ina_ch2[7] = 0;
        end
        81: begin
            mult_ina_ch1[0] = activate_res_reg_ch1[1][1];
            mult_ina_ch1[1] = activate_res_reg_ch2[1][1];
            mult_ina_ch1[2] = activate_res_reg_ch1[1][1];
            mult_ina_ch1[3] = activate_res_reg_ch2[1][1];
            mult_ina_ch1[4] = activate_res_reg_ch1[1][1];
            mult_ina_ch1[5] = activate_res_reg_ch2[1][1];
            mult_ina_ch1[6] = 0;
            mult_ina_ch1[7] = 0;
            mult_ina_ch2[0] = 0; 
            mult_ina_ch2[1] = 0;
            mult_ina_ch2[2] = 0; 
            mult_ina_ch2[3] = 0; 
            mult_ina_ch2[4] = 0; 
            mult_ina_ch2[5] = 0; 
            mult_ina_ch2[6] = 0; 
            mult_ina_ch2[7] = 0; 
        end
        default: begin
            mult_ina_ch1[0] = 0; 
            mult_ina_ch1[1] = 0; 
            mult_ina_ch1[2] = 0; 
            mult_ina_ch1[3] = 0; 
            mult_ina_ch1[4] = 0; 
            mult_ina_ch1[5] = 0; 
            mult_ina_ch1[6] = 0; 
            mult_ina_ch1[7] = 0; 
            mult_ina_ch2[0] = 0; 
            mult_ina_ch2[1] = 0; 
            mult_ina_ch2[2] = 0; 
            mult_ina_ch2[3] = 0; 
            mult_ina_ch2[4] = 0; 
            mult_ina_ch2[5] = 0; 
            mult_ina_ch2[6] = 0; 
            mult_ina_ch2[7] = 0; 
        end
    endcase
end

//mult inb for kernel
always @(*) begin
    if(round_cntr >= 9 && round_cntr <= 26) begin
        mult_inb_ch1[0] = kernel1_reg_1[0][0];
        mult_inb_ch1[1] = kernel1_reg_1[0][1];
        mult_inb_ch1[2] = kernel1_reg_1[1][0];
        mult_inb_ch1[3] = kernel1_reg_1[1][1];
        mult_inb_ch1[4] = kernel1_reg_1[0][0];
        mult_inb_ch1[5] = kernel1_reg_1[0][1];
        mult_inb_ch1[6] = kernel1_reg_1[1][0];
        mult_inb_ch1[7] = kernel1_reg_1[1][1];
        mult_inb_ch2[0] = kernel2_reg_1[0][0];
        mult_inb_ch2[1] = kernel2_reg_1[0][1];
        mult_inb_ch2[2] = kernel2_reg_1[1][0];
        mult_inb_ch2[3] = kernel2_reg_1[1][1];
        mult_inb_ch2[4] = kernel2_reg_1[0][0];
        mult_inb_ch2[5] = kernel2_reg_1[0][1];
        mult_inb_ch2[6] = kernel2_reg_1[1][0];
        mult_inb_ch2[7] = kernel2_reg_1[1][1];
    end
    else if(round_cntr >= 34 && round_cntr <= 51) begin
        mult_inb_ch1[0] = kernel1_reg_2[0][0];
        mult_inb_ch1[1] = kernel1_reg_2[0][1];
        mult_inb_ch1[2] = kernel1_reg_2[1][0];
        mult_inb_ch1[3] = kernel1_reg_2[1][1];
        mult_inb_ch1[4] = kernel1_reg_2[0][0];
        mult_inb_ch1[5] = kernel1_reg_2[0][1];
        mult_inb_ch1[6] = kernel1_reg_2[1][0];
        mult_inb_ch1[7] = kernel1_reg_2[1][1];
        mult_inb_ch2[0] = kernel2_reg_2[0][0];
        mult_inb_ch2[1] = kernel2_reg_2[0][1];
        mult_inb_ch2[2] = kernel2_reg_2[1][0];
        mult_inb_ch2[3] = kernel2_reg_2[1][1];
        mult_inb_ch2[4] = kernel2_reg_2[0][0];
        mult_inb_ch2[5] = kernel2_reg_2[0][1];
        mult_inb_ch2[6] = kernel2_reg_2[1][0];
        mult_inb_ch2[7] = kernel2_reg_2[1][1];
    end
    else if(round_cntr >= 59 && round_cntr <= 76) begin
        mult_inb_ch1[0] = kernel1_reg_3[0][0];
        mult_inb_ch1[1] = kernel1_reg_3[0][1];
        mult_inb_ch1[2] = kernel1_reg_3[1][0];
        mult_inb_ch1[3] = kernel1_reg_3[1][1];
        mult_inb_ch1[4] = kernel1_reg_3[0][0];
        mult_inb_ch1[5] = kernel1_reg_3[0][1];
        mult_inb_ch1[6] = kernel1_reg_3[1][0];
        mult_inb_ch1[7] = kernel1_reg_3[1][1];
        mult_inb_ch2[0] = kernel2_reg_3[0][0];
        mult_inb_ch2[1] = kernel2_reg_3[0][1];
        mult_inb_ch2[2] = kernel2_reg_3[1][0];
        mult_inb_ch2[3] = kernel2_reg_3[1][1];
        mult_inb_ch2[4] = kernel2_reg_3[0][0];
        mult_inb_ch2[5] = kernel2_reg_3[0][1];
        mult_inb_ch2[6] = kernel2_reg_3[1][0];
        mult_inb_ch2[7] = kernel2_reg_3[1][1];
    end
    else if(round_cntr == 78) begin
        mult_inb_ch1[0] = weight_reg[0][0]; 
        mult_inb_ch1[1] = weight_reg[0][1]; 
        mult_inb_ch1[2] = weight_reg[0][4]; 
        mult_inb_ch1[3] = weight_reg[0][5]; 
        mult_inb_ch1[4] = weight_reg[1][0]; 
        mult_inb_ch1[5] = weight_reg[1][1]; 
        mult_inb_ch1[6] = weight_reg[1][4]; 
        mult_inb_ch1[7] = weight_reg[1][5]; 
        mult_inb_ch2[0] = weight_reg[2][0]; 
        mult_inb_ch2[1] = weight_reg[2][1]; 
        mult_inb_ch2[2] = weight_reg[2][4]; 
        mult_inb_ch2[3] = weight_reg[2][5]; 
        mult_inb_ch2[4] = 0; 
        mult_inb_ch2[5] = 0; 
        mult_inb_ch2[6] = 0; 
        mult_inb_ch2[7] = 0; 
    end
    else if(round_cntr == 79) begin
        mult_inb_ch1[0] = weight_reg[0][2]; 
        mult_inb_ch1[1] = weight_reg[0][6]; 
        mult_inb_ch1[2] = weight_reg[1][2]; 
        mult_inb_ch1[3] = weight_reg[1][6]; 
        mult_inb_ch1[4] = weight_reg[2][2]; 
        mult_inb_ch1[5] = weight_reg[2][6]; 
        mult_inb_ch1[6] = 0; 
        mult_inb_ch1[7] = 0; 
        mult_inb_ch2[0] = 0; 
        mult_inb_ch2[1] = 0; 
        mult_inb_ch2[2] = 0; 
        mult_inb_ch2[3] = 0; 
        mult_inb_ch2[4] = 0; 
        mult_inb_ch2[5] = 0; 
        mult_inb_ch2[6] = 0; 
        mult_inb_ch2[7] = 0; 
    end
    else if(round_cntr == 81) begin
        mult_inb_ch1[0] = weight_reg[0][3]; 
        mult_inb_ch1[1] = weight_reg[0][7]; 
        mult_inb_ch1[2] = weight_reg[1][3]; 
        mult_inb_ch1[3] = weight_reg[1][7]; 
        mult_inb_ch1[4] = weight_reg[2][3]; 
        mult_inb_ch1[5] = weight_reg[2][7]; 
        mult_inb_ch1[6] = 0; 
        mult_inb_ch1[7] = 0; 
        mult_inb_ch2[0] = 0; 
        mult_inb_ch2[1] = 0; 
        mult_inb_ch2[2] = 0; 
        mult_inb_ch2[3] = 0; 
        mult_inb_ch2[4] = 0; 
        mult_inb_ch2[5] = 0; 
        mult_inb_ch2[6] = 0; 
        mult_inb_ch2[7] = 0; 
    end
    else begin
        mult_inb_ch1[0] = 0; 
        mult_inb_ch1[1] = 0; 
        mult_inb_ch1[2] = 0; 
        mult_inb_ch1[3] = 0; 
        mult_inb_ch1[4] = 0; 
        mult_inb_ch1[5] = 0; 
        mult_inb_ch1[6] = 0; 
        mult_inb_ch1[7] = 0; 
        mult_inb_ch2[0] = 0; 
        mult_inb_ch2[1] = 0; 
        mult_inb_ch2[2] = 0; 
        mult_inb_ch2[3] = 0; 
        mult_inb_ch2[4] = 0; 
        mult_inb_ch2[5] = 0; 
        mult_inb_ch2[6] = 0; 
        mult_inb_ch2[7] = 0; 
    end
end


//storing mult results
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<8; i+=1) begin
            conv_mult_res_reg_ch1[i] <= 0;
            conv_mult_res_reg_ch2[i] <= 0;
        end
    end
    else begin
        if(round_cntr >= 9 && round_cntr <= 76) begin
            for(integer i=0; i<8; i+=1) begin
                conv_mult_res_reg_ch1[i] <= mult_out_ch1[i];
                conv_mult_res_reg_ch2[i] <= mult_out_ch2[i];
            end
        end
        else begin
            for(integer i=0; i<8; i+=1) begin
                conv_mult_res_reg_ch1[i] <= conv_mult_res_reg_ch1[i];
                conv_mult_res_reg_ch2[i] <= conv_mult_res_reg_ch2[i];
            end
        end
    end
end

//out for conv_reg
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<6; i+=1) begin
            for(integer j=0; j<6; j+=1) begin
                conv_res1_reg[i][j] <= 0;
                conv_res2_reg[i][j] <= 0;
            end
        end
    end
    else begin
        case(round_cntr)
            0: begin
                for(integer i=0; i<6; i+=1) begin
                    for(integer j=0; j<6; j+=1) begin
                        conv_res1_reg[i][j] <= 0;
                        conv_res2_reg[i][j] <= 0;
                    end
                end
            end
            10, 35, 60: begin
                conv_res1_reg[0][0] <= add_out_ch1[0];
                conv_res1_reg[0][1] <= add_out_ch1[1];
                conv_res2_reg[0][0] <= add_out_ch2[0];
                conv_res2_reg[0][1] <= add_out_ch2[1];
            end
            11, 36, 61: begin
                conv_res1_reg[0][2] <= add_out_ch1[0];
                conv_res1_reg[0][3] <= add_out_ch1[1];
                conv_res2_reg[0][2] <= add_out_ch2[0];
                conv_res2_reg[0][3] <= add_out_ch2[1];
            end
            12, 37, 62: begin
                conv_res1_reg[0][4] <= add_out_ch1[0];
                conv_res1_reg[0][5] <= add_out_ch1[1];
                conv_res2_reg[0][4] <= add_out_ch2[0];
                conv_res2_reg[0][5] <= add_out_ch2[1];
            end
            13, 38, 63: begin
                conv_res1_reg[1][0] <= add_out_ch1[0];
                conv_res1_reg[1][1] <= add_out_ch1[1];
                conv_res2_reg[1][0] <= add_out_ch2[0];
                conv_res2_reg[1][1] <= add_out_ch2[1];
            end
            14, 39, 64: begin
                conv_res1_reg[1][2] <= add_out_ch1[0];
                conv_res1_reg[1][3] <= add_out_ch1[1];
                conv_res2_reg[1][2] <= add_out_ch2[0];
                conv_res2_reg[1][3] <= add_out_ch2[1];
            end
            15, 40, 65: begin
                conv_res1_reg[1][4] <= add_out_ch1[0];
                conv_res1_reg[1][5] <= add_out_ch1[1];
                conv_res2_reg[1][4] <= add_out_ch2[0];
                conv_res2_reg[1][5] <= add_out_ch2[1];
            end
            16, 41, 66: begin
                conv_res1_reg[2][0] <= add_out_ch1[0];
                conv_res1_reg[2][1] <= add_out_ch1[1];
                conv_res2_reg[2][0] <= add_out_ch2[0];
                conv_res2_reg[2][1] <= add_out_ch2[1];
            end
            17, 42, 67: begin
                conv_res1_reg[2][2] <= add_out_ch1[0];
                conv_res1_reg[2][3] <= add_out_ch1[1];
                conv_res2_reg[2][2] <= add_out_ch2[0];
                conv_res2_reg[2][3] <= add_out_ch2[1];
            end
            18, 43, 68: begin
                conv_res1_reg[2][4] <= add_out_ch1[0];
                conv_res1_reg[2][5] <= add_out_ch1[1];
                conv_res2_reg[2][4] <= add_out_ch2[0];
                conv_res2_reg[2][5] <= add_out_ch2[1];
            end
            19, 44, 69: begin
                conv_res1_reg[3][0] <= add_out_ch1[0];
                conv_res1_reg[3][1] <= add_out_ch1[1];
                conv_res2_reg[3][0] <= add_out_ch2[0];
                conv_res2_reg[3][1] <= add_out_ch2[1];
            end
            20, 45, 70: begin
                conv_res1_reg[3][2] <= add_out_ch1[0];
                conv_res1_reg[3][3] <= add_out_ch1[1];
                conv_res2_reg[3][2] <= add_out_ch2[0];
                conv_res2_reg[3][3] <= add_out_ch2[1];
            end
            21, 46, 71: begin
                conv_res1_reg[3][4] <= add_out_ch1[0];
                conv_res1_reg[3][5] <= add_out_ch1[1];
                conv_res2_reg[3][4] <= add_out_ch2[0];
                conv_res2_reg[3][5] <= add_out_ch2[1];
            end
            22, 47, 72: begin
                conv_res1_reg[4][0] <= add_out_ch1[0];
                conv_res1_reg[5][0] <= add_out_ch1[1];
                conv_res2_reg[4][0] <= add_out_ch2[0];
                conv_res2_reg[5][0] <= add_out_ch2[1];
            end
            23, 48, 73: begin
                conv_res1_reg[4][1] <= add_out_ch1[0];
                conv_res1_reg[5][1] <= add_out_ch1[1];
                conv_res2_reg[4][1] <= add_out_ch2[0];
                conv_res2_reg[5][1] <= add_out_ch2[1];
            end
            24, 49, 74: begin
                conv_res1_reg[4][2] <= add_out_ch1[0];
                conv_res1_reg[5][2] <= add_out_ch1[1];
                conv_res2_reg[4][2] <= add_out_ch2[0];
                conv_res2_reg[5][2] <= add_out_ch2[1];
            end
            25, 50, 75: begin
                conv_res1_reg[4][3] <= add_out_ch1[0];
                conv_res1_reg[5][3] <= add_out_ch1[1];
                conv_res2_reg[4][3] <= add_out_ch2[0];
                conv_res2_reg[5][3] <= add_out_ch2[1];
            end
            26, 51, 76: begin
                conv_res1_reg[4][4] <= add_out_ch1[0];
                conv_res1_reg[5][4] <= add_out_ch1[1];
                conv_res2_reg[4][4] <= add_out_ch2[0];
                conv_res2_reg[5][4] <= add_out_ch2[1];
            end
            27, 52, 77: begin
                conv_res1_reg[4][5] <= add_out_ch1[0];
                conv_res1_reg[5][5] <= add_out_ch1[1];
                conv_res2_reg[4][5] <= add_out_ch2[0];
                conv_res2_reg[5][5] <= add_out_ch2[1];
            end
            default: begin
                for(integer i=0; i<6; i+=1) begin
                    for(integer j=0; j<6; j+=1) begin
                        conv_res1_reg[i][j] <= conv_res1_reg[i][j];
                        conv_res2_reg[i][j] <= conv_res2_reg[i][j];
                    end
                end
            end
        endcase
        //$display("%d", round_cntr);
        //for(integer i=0; i<6; i+=1) begin
        //    $display("%f %f %f %f %f %f", float32_to_float64(conv_res2_reg[i][0]), float32_to_float64(conv_res2_reg[i][1]), float32_to_float64(conv_res2_reg[i][2]), float32_to_float64(conv_res2_reg[i][3]), float32_to_float64(conv_res2_reg[i][4]), float32_to_float64(conv_res2_reg[i][5]));
        //end
        //$display("");
    end
end

//ina for sum3
//always @(*) begin
//    if(round_cntr >= 10 && round_cntr <= 77) begin
//        sum3_ina_ch1[0] = conv_mult_res_reg_ch1[3]; 
//        sum3_ina_ch1[1] = conv_mult_res_reg_ch1[7]; 
//        sum3_ina_ch1[2] = conv_mult_res_reg_ch1[0]; 
//        sum3_ina_ch1[3] = conv_mult_res_reg_ch1[4]; 
//        sum3_ina_ch2[0] = conv_mult_res_reg_ch2[3]; 
//        sum3_ina_ch2[1] = conv_mult_res_reg_ch2[7]; 
//        sum3_ina_ch2[2] = conv_mult_res_reg_ch2[0]; 
//        sum3_ina_ch2[3] = conv_mult_res_reg_ch2[4]; 
//    end
//    else if(round_cntr == 81) begin
//        sum3_ina_ch1[0] = fc_mult_res_reg_ch1[0]; 
//        sum3_ina_ch1[1] = fc_mult_res_reg_ch1[3]; 
//        sum3_ina_ch1[2] = fc_mult_res_reg_ch1[6]; 
//        sum3_ina_ch1[3] = fc_mult_res_reg_ch2[1]; 
//        sum3_ina_ch2[0] = fc_mult_res_reg_ch2[4]; 
//        sum3_ina_ch2[1] = sum3_out_ch2[0]; 
//        sum3_ina_ch2[2] = sum3_out_ch1[0]; 
//        sum3_ina_ch2[3] = sum3_out_ch1[2]; 
//    end
//    else if(round_cntr == 82) begin
//        sum3_ina_ch1[0] = fc_mult_res_reg_ch1[0]; 
//        sum3_ina_ch1[1] = fc_mult_res_reg_ch1[2]; 
//        sum3_ina_ch1[2] = fc_mult_res_reg_ch1[4]; 
//        sum3_ina_ch1[3] = sum3_out_ch1[2]; 
//        sum3_ina_ch2[0] = 0; 
//        sum3_ina_ch2[1] = 0; 
//        sum3_ina_ch2[2] = 0; 
//        sum3_ina_ch2[3] = 0; 
//    end
//    else if(round_cntr == 83) begin
//        sum3_ina_ch1[0] = exp_out_ch1; 
//        sum3_ina_ch1[1] = 0; 
//        sum3_ina_ch1[2] = 0; 
//        sum3_ina_ch1[3] = 0; 
//        sum3_ina_ch2[0] = 0; 
//        sum3_ina_ch2[1] = 0; 
//        sum3_ina_ch2[2] = 0; 
//        sum3_ina_ch2[3] = 0; 
//    end
//    else begin
//        sum3_ina_ch1[0] = 0; 
//        sum3_ina_ch1[1] = 0; 
//        sum3_ina_ch1[2] = 0; 
//        sum3_ina_ch1[3] = 0; 
//        sum3_ina_ch2[0] = 0; 
//        sum3_ina_ch2[1] = 0; 
//        sum3_ina_ch2[2] = 0; 
//        sum3_ina_ch2[3] = 0; 
//    end
//end
//
////inb for sum3
//always @(*) begin
//    if(round_cntr >= 10 && round_cntr <= 77) begin 
//        sum3_inb_ch1[0] = sum3_out_ch1[2];
//        sum3_inb_ch1[1] = sum3_out_ch1[3];
//        sum3_inb_ch1[2] = conv_mult_res_reg_ch1[1];
//        sum3_inb_ch1[3] = conv_mult_res_reg_ch1[5];
//        sum3_inb_ch2[0] = sum3_out_ch2[2];
//        sum3_inb_ch2[1] = sum3_out_ch2[3];
//        sum3_inb_ch2[2] = conv_mult_res_reg_ch2[1];
//        sum3_inb_ch2[3] = conv_mult_res_reg_ch2[5];
//    end
//    else if(round_cntr == 81) begin
//        sum3_inb_ch1[0] = fc_mult_res_reg_ch1[1];
//        sum3_inb_ch1[1] = fc_mult_res_reg_ch1[4];
//        sum3_inb_ch1[2] = fc_mult_res_reg_ch1[7];
//        sum3_inb_ch1[3] = fc_mult_res_reg_ch2[2];
//        sum3_inb_ch2[0] = fc_mult_res_reg_ch2[5];
//        sum3_inb_ch2[1] = fc_mult_res_reg_ch2[7];
//        sum3_inb_ch2[2] = sum3_out_ch1[1];
//        sum3_inb_ch2[3] = sum3_out_ch1[3];
//    end
//    else if(round_cntr == 82) begin
//        sum3_inb_ch1[0] = fc_mult_res_reg_ch1[1];
//        sum3_inb_ch1[1] = fc_mult_res_reg_ch1[3];
//        sum3_inb_ch1[2] = fc_mult_res_reg_ch1[5];
//        sum3_inb_ch1[3] = fc_mult_res_reg_ch1[7];
//        sum3_inb_ch2[0] = 0;
//        sum3_inb_ch2[1] = 0;
//        sum3_inb_ch2[2] = 0;
//        sum3_inb_ch2[3] = 0;
//    end
//    else if(round_cntr == 83) begin
//        sum3_inb_ch1[0] = exp_out_ch2; 
//        sum3_inb_ch1[1] = 0; 
//        sum3_inb_ch1[2] = 0; 
//        sum3_inb_ch1[3] = 0; 
//        sum3_inb_ch2[0] = 0; 
//        sum3_inb_ch2[1] = 0; 
//        sum3_inb_ch2[2] = 0; 
//        sum3_inb_ch2[3] = 0; 
//    end
//    else begin
//        sum3_inb_ch1[0] = 0;
//        sum3_inb_ch1[1] = 0;
//        sum3_inb_ch1[2] = 0;
//        sum3_inb_ch1[3] = 0;
//        sum3_inb_ch2[0] = 0;
//        sum3_inb_ch2[1] = 0;
//        sum3_inb_ch2[2] = 0;
//        sum3_inb_ch2[3] = 0;
//    end
//end
//
////inc for sum3
//always @(*) begin
//    case(round_cntr)
//        10, 35, 60: begin
//            sum3_inc_ch1[0] = conv_res1_reg[0][0];
//            sum3_inc_ch1[1] = conv_res1_reg[0][1];
//            sum3_inc_ch2[0] = conv_res2_reg[0][0];
//            sum3_inc_ch2[1] = conv_res2_reg[0][1];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        11, 36, 61: begin
//            sum3_inc_ch1[0] = conv_res1_reg[0][2];
//            sum3_inc_ch1[1] = conv_res1_reg[0][3];
//            sum3_inc_ch2[0] = conv_res2_reg[0][2];
//            sum3_inc_ch2[1] = conv_res2_reg[0][3];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        12, 37, 62: begin
//            sum3_inc_ch1[0] = conv_res1_reg[0][4];
//            sum3_inc_ch1[1] = conv_res1_reg[0][5];
//            sum3_inc_ch2[0] = conv_res2_reg[0][4];
//            sum3_inc_ch2[1] = conv_res2_reg[0][5];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        13, 38, 63: begin
//            sum3_inc_ch1[0] = conv_res1_reg[1][0];
//            sum3_inc_ch1[1] = conv_res1_reg[1][1];
//            sum3_inc_ch2[0] = conv_res2_reg[1][0];
//            sum3_inc_ch2[1] = conv_res2_reg[1][1];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        14, 39, 64: begin
//            sum3_inc_ch1[0] = conv_res1_reg[1][2];
//            sum3_inc_ch1[1] = conv_res1_reg[1][3];
//            sum3_inc_ch2[0] = conv_res2_reg[1][2];
//            sum3_inc_ch2[1] = conv_res2_reg[1][3];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        15, 40, 65: begin
//            sum3_inc_ch1[0] = conv_res1_reg[1][4];
//            sum3_inc_ch1[1] = conv_res1_reg[1][5];
//            sum3_inc_ch2[0] = conv_res2_reg[1][4];
//            sum3_inc_ch2[1] = conv_res2_reg[1][5];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        16, 41, 66: begin
//            sum3_inc_ch1[0] = conv_res1_reg[2][0];
//            sum3_inc_ch1[1] = conv_res1_reg[2][1];
//            sum3_inc_ch2[0] = conv_res2_reg[2][0];
//            sum3_inc_ch2[1] = conv_res2_reg[2][1];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        17, 42, 67: begin
//            sum3_inc_ch1[0] = conv_res1_reg[2][2];
//            sum3_inc_ch1[1] = conv_res1_reg[2][3];
//            sum3_inc_ch2[0] = conv_res2_reg[2][2];
//            sum3_inc_ch2[1] = conv_res2_reg[2][3];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        18, 43, 68: begin
//            sum3_inc_ch1[0] = conv_res1_reg[2][4];
//            sum3_inc_ch1[1] = conv_res1_reg[2][5];
//            sum3_inc_ch2[0] = conv_res2_reg[2][4];
//            sum3_inc_ch2[1] = conv_res2_reg[2][5];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        19, 44, 69: begin
//            sum3_inc_ch1[0] = conv_res1_reg[3][0];
//            sum3_inc_ch1[1] = conv_res1_reg[3][1];
//            sum3_inc_ch2[0] = conv_res2_reg[3][0];
//            sum3_inc_ch2[1] = conv_res2_reg[3][1];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        20, 45, 70: begin
//            sum3_inc_ch1[0] = conv_res1_reg[3][2];
//            sum3_inc_ch1[1] = conv_res1_reg[3][3];
//            sum3_inc_ch2[0] = conv_res2_reg[3][2];
//            sum3_inc_ch2[1] = conv_res2_reg[3][3];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        21, 46, 71: begin
//            sum3_inc_ch1[0] = conv_res1_reg[3][4];
//            sum3_inc_ch1[1] = conv_res1_reg[3][5];
//            sum3_inc_ch2[0] = conv_res2_reg[3][4];
//            sum3_inc_ch2[1] = conv_res2_reg[3][5];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        22, 47, 72: begin
//            sum3_inc_ch1[0] = conv_res1_reg[4][0];
//            sum3_inc_ch1[1] = conv_res1_reg[5][0];
//            sum3_inc_ch2[0] = conv_res2_reg[4][0];
//            sum3_inc_ch2[1] = conv_res2_reg[5][0];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        23, 48, 73: begin
//            sum3_inc_ch1[0] = conv_res1_reg[4][1];
//            sum3_inc_ch1[1] = conv_res1_reg[5][1];
//            sum3_inc_ch2[0] = conv_res2_reg[4][1];
//            sum3_inc_ch2[1] = conv_res2_reg[5][1];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        24, 49, 74: begin
//            sum3_inc_ch1[0] = conv_res1_reg[4][2];
//            sum3_inc_ch1[1] = conv_res1_reg[5][2];
//            sum3_inc_ch2[0] = conv_res2_reg[4][2];
//            sum3_inc_ch2[1] = conv_res2_reg[5][2];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        25, 50, 75: begin
//            sum3_inc_ch1[0] = conv_res1_reg[4][3];
//            sum3_inc_ch1[1] = conv_res1_reg[5][3];
//            sum3_inc_ch2[0] = conv_res2_reg[4][3];
//            sum3_inc_ch2[1] = conv_res2_reg[5][3];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        26, 51, 76: begin
//            sum3_inc_ch1[0] = conv_res1_reg[4][4];
//            sum3_inc_ch1[1] = conv_res1_reg[5][4];
//            sum3_inc_ch2[0] = conv_res2_reg[4][4];
//            sum3_inc_ch2[1] = conv_res2_reg[5][4];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        27, 52, 77: begin
//            sum3_inc_ch1[0] = conv_res1_reg[4][5];
//            sum3_inc_ch1[1] = conv_res1_reg[5][5];
//            sum3_inc_ch2[0] = conv_res2_reg[4][5];
//            sum3_inc_ch2[1] = conv_res2_reg[5][5];
//            sum3_inc_ch1[2] = conv_mult_res_reg_ch1[2];
//            sum3_inc_ch1[3] = conv_mult_res_reg_ch1[6];
//            sum3_inc_ch2[2] = conv_mult_res_reg_ch2[2];
//            sum3_inc_ch2[3] = conv_mult_res_reg_ch2[6];
//        end
//        81: begin
//            sum3_inc_ch1[0] = fc_mult_res_reg_ch1[2];
//            sum3_inc_ch1[1] = fc_mult_res_reg_ch1[5];
//            sum3_inc_ch1[2] = fc_mult_res_reg_ch2[0];
//            sum3_inc_ch1[3] = fc_mult_res_reg_ch2[3];
//            sum3_inc_ch2[0] = fc_mult_res_reg_ch2[6];
//            sum3_inc_ch2[1] = fullcon_reg[2];
//            sum3_inc_ch2[2] = fullcon_reg[0];
//            sum3_inc_ch2[3] = fullcon_reg[1];
//        end
//        82: begin
//            sum3_inc_ch1[0] = fullcon_reg[0];
//            sum3_inc_ch1[1] = fullcon_reg[1];
//            sum3_inc_ch1[2] = fc_mult_res_reg_ch1[6];
//            sum3_inc_ch1[3] = fullcon_reg[2];
//            sum3_inc_ch2[0] = 0; 
//            sum3_inc_ch2[1] = 0; 
//            sum3_inc_ch2[2] = 0; 
//            sum3_inc_ch2[3] = 0; 
//        end
//        83: begin
//            sum3_inc_ch1[0] = exp_out_ch3; 
//            sum3_inc_ch1[1] = 0; 
//            sum3_inc_ch1[2] = 0; 
//            sum3_inc_ch1[3] = 0; 
//            sum3_inc_ch2[0] = 0; 
//            sum3_inc_ch2[1] = 0; 
//            sum3_inc_ch2[2] = 0; 
//            sum3_inc_ch2[3] = 0; 
//        end
//        default: begin
//            sum3_inc_ch1[0] = 0; 
//            sum3_inc_ch1[1] = 0; 
//            sum3_inc_ch2[0] = 0; 
//            sum3_inc_ch2[1] = 0; 
//            sum3_inc_ch1[2] = 0;
//            sum3_inc_ch1[3] = 0;
//            sum3_inc_ch2[2] = 0;
//            sum3_inc_ch2[3] = 0;
//        end
//    endcase
//end


//ina for sum4
always @(*) begin
    if(round_cntr >= 10 && round_cntr <= 77) begin
        sum4_ina_ch1[0] = conv_mult_res_reg_ch1[0];
        sum4_ina_ch1[1] = conv_mult_res_reg_ch1[4];
        sum4_ina_ch2[0] = conv_mult_res_reg_ch2[0];
        sum4_ina_ch2[1] = conv_mult_res_reg_ch2[4];
    end
    else if(round_cntr == 79) begin
        sum4_ina_ch1[0] = fc_mult_res_reg_ch1[0];
        sum4_ina_ch1[1] = fc_mult_res_reg_ch1[4];
        sum4_ina_ch2[0] = fc_mult_res_reg_ch2[0];
        sum4_ina_ch2[1] = 0;
    end
    else if(round_cntr == 80) begin
        sum4_ina_ch1[0] = fc_mult_res_reg_ch1[0];
        sum4_ina_ch1[1] = fc_mult_res_reg_ch1[2];
        sum4_ina_ch2[0] = fc_mult_res_reg_ch1[4];
        sum4_ina_ch2[1] = 0;
    end
    else if(round_cntr == 82) begin
        sum4_ina_ch1[0] = fc_mult_res_reg_ch1[0];
        sum4_ina_ch1[1] = fc_mult_res_reg_ch1[2];
        sum4_ina_ch2[0] = fc_mult_res_reg_ch1[4];
        sum4_ina_ch2[1] = 0;
    end
    else if(round_cntr == 83) begin
        sum4_ina_ch1[0] = exp_out_ch1;
        sum4_ina_ch1[1] = 0;
        sum4_ina_ch2[0] = 0;
        sum4_ina_ch2[1] = 0;
    end
    else begin
        sum4_ina_ch1[0] = 0;
        sum4_ina_ch1[1] = 0;
        sum4_ina_ch2[0] = 0;
        sum4_ina_ch2[1] = 0;
    end
end

//inb for sum4
always @(*) begin
    if(round_cntr >= 10 && round_cntr <= 77) begin
        sum4_inb_ch1[0] = conv_mult_res_reg_ch1[1];
        sum4_inb_ch1[1] = conv_mult_res_reg_ch1[5];
        sum4_inb_ch2[0] = conv_mult_res_reg_ch2[1];
        sum4_inb_ch2[1] = conv_mult_res_reg_ch2[5];
    end
    else if(round_cntr == 79) begin
        sum4_inb_ch1[0] = fc_mult_res_reg_ch1[1];
        sum4_inb_ch1[1] = fc_mult_res_reg_ch1[5];
        sum4_inb_ch2[0] = fc_mult_res_reg_ch2[1];
        sum4_inb_ch2[1] = 0;
    end
    else if(round_cntr == 80) begin
        sum4_inb_ch1[0] = fc_mult_res_reg_ch1[1];
        sum4_inb_ch1[1] = fc_mult_res_reg_ch1[3];
        sum4_inb_ch2[0] = fc_mult_res_reg_ch1[5];
        sum4_inb_ch2[1] = 0;
    end
    else if(round_cntr == 82) begin
        sum4_inb_ch1[0] = fc_mult_res_reg_ch1[1];
        sum4_inb_ch1[1] = fc_mult_res_reg_ch1[3];
        sum4_inb_ch2[0] = fc_mult_res_reg_ch1[5];
        sum4_inb_ch2[1] = 0;
    end
    else if(round_cntr == 83) begin
        sum4_inb_ch1[0] = exp_out_ch2;
        sum4_inb_ch1[1] = 0;
        sum4_inb_ch2[0] = 0;
        sum4_inb_ch2[1] = 0;
    end
    else begin
        sum4_inb_ch1[0] = 0;
        sum4_inb_ch1[1] = 0;
        sum4_inb_ch2[0] = 0;
        sum4_inb_ch2[1] = 0;
    end
end

//inc for sum4
always @(*) begin
    if(round_cntr >= 10 && round_cntr <= 77) begin
        sum4_inc_ch1[0] = conv_mult_res_reg_ch1[2];
        sum4_inc_ch1[1] = conv_mult_res_reg_ch1[6];
        sum4_inc_ch2[0] = conv_mult_res_reg_ch2[2];
        sum4_inc_ch2[1] = conv_mult_res_reg_ch2[6];
    end
    else if(round_cntr == 79) begin
        sum4_inc_ch1[0] = fc_mult_res_reg_ch1[2];
        sum4_inc_ch1[1] = fc_mult_res_reg_ch1[6];
        sum4_inc_ch2[0] = fc_mult_res_reg_ch2[2];
        sum4_inc_ch2[1] = 0;
    end
    else if(round_cntr == 83) begin
        sum4_inc_ch1[0] = exp_out_ch3;
        sum4_inc_ch1[1] = 0;
        sum4_inc_ch2[0] = 0;
        sum4_inc_ch2[1] = 0;
    end
    else begin
        sum4_inc_ch1[0] = 0;
        sum4_inc_ch1[1] = 0;
        sum4_inc_ch2[0] = 0;
        sum4_inc_ch2[1] = 0;
    end
end

//ind for sum4
always @(*) begin
    if(round_cntr >= 10 && round_cntr <= 77) begin
        sum4_ind_ch1[0] = conv_mult_res_reg_ch1[3];
        sum4_ind_ch1[1] = conv_mult_res_reg_ch1[7];
        sum4_ind_ch2[0] = conv_mult_res_reg_ch2[3];
        sum4_ind_ch2[1] = conv_mult_res_reg_ch2[7];
    end
    else if(round_cntr == 79) begin
        sum4_ind_ch1[0] = fc_mult_res_reg_ch1[3];
        sum4_ind_ch1[1] = fc_mult_res_reg_ch1[7];
        sum4_ind_ch2[0] = fc_mult_res_reg_ch2[3];
        sum4_ind_ch2[1] = 0;
    end
    else begin
        sum4_ind_ch1[0] = 0;
        sum4_ind_ch1[1] = 0;
        sum4_ind_ch2[0] = 0;
        sum4_ind_ch2[1] = 0;
    end
end

//ina for add
always @(*) begin
    case(round_cntr)
        10, 35, 60: begin
            add_ina_ch1[0] = conv_res1_reg[0][0];
            add_ina_ch1[1] = conv_res1_reg[0][1];
            add_ina_ch2[0] = conv_res2_reg[0][0];
            add_ina_ch2[1] = conv_res2_reg[0][1];
        end
        11, 36, 61: begin
            add_ina_ch1[0] = conv_res1_reg[0][2];
            add_ina_ch1[1] = conv_res1_reg[0][3];
            add_ina_ch2[0] = conv_res2_reg[0][2];
            add_ina_ch2[1] = conv_res2_reg[0][3];
        end
        12, 37, 62: begin
            add_ina_ch1[0] = conv_res1_reg[0][4];
            add_ina_ch1[1] = conv_res1_reg[0][5];
            add_ina_ch2[0] = conv_res2_reg[0][4];
            add_ina_ch2[1] = conv_res2_reg[0][5];
        end
        13, 38, 63: begin
            add_ina_ch1[0] = conv_res1_reg[1][0];
            add_ina_ch1[1] = conv_res1_reg[1][1];
            add_ina_ch2[0] = conv_res2_reg[1][0];
            add_ina_ch2[1] = conv_res2_reg[1][1];
        end
        14, 39, 64: begin
            add_ina_ch1[0] = conv_res1_reg[1][2];
            add_ina_ch1[1] = conv_res1_reg[1][3];
            add_ina_ch2[0] = conv_res2_reg[1][2];
            add_ina_ch2[1] = conv_res2_reg[1][3];
        end
        15, 40, 65: begin
            add_ina_ch1[0] = conv_res1_reg[1][4];
            add_ina_ch1[1] = conv_res1_reg[1][5];
            add_ina_ch2[0] = conv_res2_reg[1][4];
            add_ina_ch2[1] = conv_res2_reg[1][5];
        end
        16, 41, 66: begin
            add_ina_ch1[0] = conv_res1_reg[2][0];
            add_ina_ch1[1] = conv_res1_reg[2][1];
            add_ina_ch2[0] = conv_res2_reg[2][0];
            add_ina_ch2[1] = conv_res2_reg[2][1];
        end
        17, 42, 67: begin
            add_ina_ch1[0] = conv_res1_reg[2][2];
            add_ina_ch1[1] = conv_res1_reg[2][3];
            add_ina_ch2[0] = conv_res2_reg[2][2];
            add_ina_ch2[1] = conv_res2_reg[2][3];
        end
        18, 43, 68: begin
            add_ina_ch1[0] = conv_res1_reg[2][4];
            add_ina_ch1[1] = conv_res1_reg[2][5];
            add_ina_ch2[0] = conv_res2_reg[2][4];
            add_ina_ch2[1] = conv_res2_reg[2][5];
        end
        19, 44, 69: begin
            add_ina_ch1[0] = conv_res1_reg[3][0];
            add_ina_ch1[1] = conv_res1_reg[3][1];
            add_ina_ch2[0] = conv_res2_reg[3][0];
            add_ina_ch2[1] = conv_res2_reg[3][1];
        end
        20, 45, 70: begin
            add_ina_ch1[0] = conv_res1_reg[3][2];
            add_ina_ch1[1] = conv_res1_reg[3][3];
            add_ina_ch2[0] = conv_res2_reg[3][2];
            add_ina_ch2[1] = conv_res2_reg[3][3];
        end
        21, 46, 71: begin
            add_ina_ch1[0] = conv_res1_reg[3][4];
            add_ina_ch1[1] = conv_res1_reg[3][5];
            add_ina_ch2[0] = conv_res2_reg[3][4];
            add_ina_ch2[1] = conv_res2_reg[3][5];
        end
        22, 47, 72: begin
            add_ina_ch1[0] = conv_res1_reg[4][0];
            add_ina_ch1[1] = conv_res1_reg[5][0];
            add_ina_ch2[0] = conv_res2_reg[4][0];
            add_ina_ch2[1] = conv_res2_reg[5][0];
        end
        23, 48, 73: begin
            add_ina_ch1[0] = conv_res1_reg[4][1];
            add_ina_ch1[1] = conv_res1_reg[5][1];
            add_ina_ch2[0] = conv_res2_reg[4][1];
            add_ina_ch2[1] = conv_res2_reg[5][1];
        end
        24, 49, 74: begin
            add_ina_ch1[0] = conv_res1_reg[4][2];
            add_ina_ch1[1] = conv_res1_reg[5][2];
            add_ina_ch2[0] = conv_res2_reg[4][2];
            add_ina_ch2[1] = conv_res2_reg[5][2];
        end
        25, 50, 75: begin
            add_ina_ch1[0] = conv_res1_reg[4][3];
            add_ina_ch1[1] = conv_res1_reg[5][3];
            add_ina_ch2[0] = conv_res2_reg[4][3];
            add_ina_ch2[1] = conv_res2_reg[5][3];
        end
        26, 51, 76: begin
            add_ina_ch1[0] = conv_res1_reg[4][4];
            add_ina_ch1[1] = conv_res1_reg[5][4];
            add_ina_ch2[0] = conv_res2_reg[4][4];
            add_ina_ch2[1] = conv_res2_reg[5][4];
        end
        27, 52, 77: begin
            add_ina_ch1[0] = conv_res1_reg[4][5];
            add_ina_ch1[1] = conv_res1_reg[5][5];
            add_ina_ch2[0] = conv_res2_reg[4][5];
            add_ina_ch2[1] = conv_res2_reg[5][5];
        end
        79, 80, 82: begin
            add_ina_ch1[0] = fullcon_reg[0];
            add_ina_ch1[1] = fullcon_reg[1];
            add_ina_ch2[0] = fullcon_reg[2];
            add_ina_ch2[1] = 0;
        end
        default: begin
            add_ina_ch1[0] = 0;
            add_ina_ch1[1] = 0;
            add_ina_ch2[0] = 0;
            add_ina_ch2[1] = 0;
        end
    endcase
end

//inb for add
always @(*) begin
    if(round_cntr >= 10 && round_cntr <= 77) begin 
        add_inb_ch1[0] = sum4_out_ch1[0];
        add_inb_ch1[1] = sum4_out_ch1[1];
        add_inb_ch2[0] = sum4_out_ch2[0];
        add_inb_ch2[1] = sum4_out_ch2[1];
    end
    else if(round_cntr == 79 || round_cntr == 80 || round_cntr == 82) begin
        add_inb_ch1[0] = sum4_out_ch1[0];
        add_inb_ch1[1] = sum4_out_ch1[1];
        add_inb_ch2[0] = sum4_out_ch2[0];
        add_inb_ch2[1] = 0;
    end
    else begin
        add_inb_ch1[0] = 0;
        add_inb_ch1[1] = 0;
        add_inb_ch2[0] = 0;
        add_inb_ch2[1] = 0;
    end
end

DW_fp_mult_inst Fp_Mult_0(.inst_a(mult_ina_ch1[0]), .inst_b(mult_inb_ch1[0]), .inst_rnd(3'b000), .z_inst(mult_out_ch1[0]));
DW_fp_mult_inst Fp_Mult_1(.inst_a(mult_ina_ch1[1]), .inst_b(mult_inb_ch1[1]), .inst_rnd(3'b000), .z_inst(mult_out_ch1[1]));
DW_fp_mult_inst Fp_Mult_2(.inst_a(mult_ina_ch1[2]), .inst_b(mult_inb_ch1[2]), .inst_rnd(3'b000), .z_inst(mult_out_ch1[2]));
DW_fp_mult_inst Fp_Mult_3(.inst_a(mult_ina_ch1[3]), .inst_b(mult_inb_ch1[3]), .inst_rnd(3'b000), .z_inst(mult_out_ch1[3]));
DW_fp_mult_inst Fp_Mult_4(.inst_a(mult_ina_ch1[4]), .inst_b(mult_inb_ch1[4]), .inst_rnd(3'b000), .z_inst(mult_out_ch1[4]));
DW_fp_mult_inst Fp_Mult_5(.inst_a(mult_ina_ch1[5]), .inst_b(mult_inb_ch1[5]), .inst_rnd(3'b000), .z_inst(mult_out_ch1[5]));
DW_fp_mult_inst Fp_Mult_6(.inst_a(mult_ina_ch1[6]), .inst_b(mult_inb_ch1[6]), .inst_rnd(3'b000), .z_inst(mult_out_ch1[6]));
DW_fp_mult_inst Fp_Mult_7(.inst_a(mult_ina_ch1[7]), .inst_b(mult_inb_ch1[7]), .inst_rnd(3'b000), .z_inst(mult_out_ch1[7]));
DW_fp_mult_inst Fp_Mult_8(.inst_a(mult_ina_ch2[0]), .inst_b(mult_inb_ch2[0]), .inst_rnd(3'b000), .z_inst(mult_out_ch2[0]));
DW_fp_mult_inst Fp_Mult_9(.inst_a(mult_ina_ch2[1]), .inst_b(mult_inb_ch2[1]), .inst_rnd(3'b000), .z_inst(mult_out_ch2[1]));
DW_fp_mult_inst Fp_Mult_10(.inst_a(mult_ina_ch2[2]), .inst_b(mult_inb_ch2[2]), .inst_rnd(3'b000), .z_inst(mult_out_ch2[2]));
DW_fp_mult_inst Fp_Mult_11(.inst_a(mult_ina_ch2[3]), .inst_b(mult_inb_ch2[3]), .inst_rnd(3'b000), .z_inst(mult_out_ch2[3]));
DW_fp_mult_inst Fp_Mult_12(.inst_a(mult_ina_ch2[4]), .inst_b(mult_inb_ch2[4]), .inst_rnd(3'b000), .z_inst(mult_out_ch2[4]));
DW_fp_mult_inst Fp_Mult_13(.inst_a(mult_ina_ch2[5]), .inst_b(mult_inb_ch2[5]), .inst_rnd(3'b000), .z_inst(mult_out_ch2[5]));
DW_fp_mult_inst Fp_Mult_14(.inst_a(mult_ina_ch2[6]), .inst_b(mult_inb_ch2[6]), .inst_rnd(3'b000), .z_inst(mult_out_ch2[6]));
DW_fp_mult_inst Fp_Mult_15(.inst_a(mult_ina_ch2[7]), .inst_b(mult_inb_ch2[7]), .inst_rnd(3'b000), .z_inst(mult_out_ch2[7]));

DW_fp_sum4_inst Fp_Sum4_ch1_0(.inst_a(sum4_ina_ch1[0]), .inst_b(sum4_inb_ch1[0]), .inst_c(sum4_inc_ch1[0]), .inst_d(sum4_ind_ch1[0]), .z_inst(sum4_out_ch1[0]), .inst_rnd(3'b000));
DW_fp_sum4_inst Fp_Sum4_ch1_1(.inst_a(sum4_ina_ch1[1]), .inst_b(sum4_inb_ch1[1]), .inst_c(sum4_inc_ch1[1]), .inst_d(sum4_ind_ch1[1]), .z_inst(sum4_out_ch1[1]), .inst_rnd(3'b000));
DW_fp_sum4_inst Fp_Sum4_ch2_0(.inst_a(sum4_ina_ch2[0]), .inst_b(sum4_inb_ch2[0]), .inst_c(sum4_inc_ch2[0]), .inst_d(sum4_ind_ch2[0]), .z_inst(sum4_out_ch2[0]), .inst_rnd(3'b000));
DW_fp_sum4_inst Fp_Sum4_ch2_1(.inst_a(sum4_ina_ch2[1]), .inst_b(sum4_inb_ch2[1]), .inst_c(sum4_inc_ch2[1]), .inst_d(sum4_ind_ch2[1]), .z_inst(sum4_out_ch2[1]), .inst_rnd(3'b000));

DW_fp_add_inst Fp_add_ch1_0(.inst_a(add_ina_ch1[0]), .inst_b(add_inb_ch1[0]), .z_inst(add_out_ch1[0]), .inst_rnd(3'b000));
DW_fp_add_inst Fp_add_ch1_1(.inst_a(add_ina_ch1[1]), .inst_b(add_inb_ch1[1]), .z_inst(add_out_ch1[1]), .inst_rnd(3'b000));
DW_fp_add_inst Fp_add_ch2_0(.inst_a(add_ina_ch2[0]), .inst_b(add_inb_ch2[0]), .z_inst(add_out_ch2[0]), .inst_rnd(3'b000));
DW_fp_add_inst Fp_add_ch2_1(.inst_a(add_ina_ch2[1]), .inst_b(add_inb_ch2[1]), .z_inst(add_out_ch2[1]), .inst_rnd(3'b000));

//DW_fp_sum3_inst Fp_Sum3_ch1_2(.inst_a(sum3_ina_ch1[2]), .inst_b(sum3_inb_ch1[2]), .inst_c(sum3_inc_ch1[2]), .inst_rnd(3'b000), .z_inst(sum3_out_ch1[2]));
//DW_fp_sum3_inst Fp_Sum3_ch1_0(.inst_a(sum3_ina_ch1[0]), .inst_b(sum3_inb_ch1[0]), .inst_c(sum3_inc_ch1[0]), .inst_rnd(3'b000), .z_inst(sum3_out_ch1[0]));
//DW_fp_sum3_inst Fp_Sum3_ch1_3(.inst_a(sum3_ina_ch1[3]), .inst_b(sum3_inb_ch1[3]), .inst_c(sum3_inc_ch1[3]), .inst_rnd(3'b000), .z_inst(sum3_out_ch1[3]));
//DW_fp_sum3_inst Fp_Sum3_ch1_1(.inst_a(sum3_ina_ch1[1]), .inst_b(sum3_inb_ch1[1]), .inst_c(sum3_inc_ch1[1]), .inst_rnd(3'b000), .z_inst(sum3_out_ch1[1]));
//DW_fp_sum3_inst Fp_Sum3_ch2_2(.inst_a(sum3_ina_ch2[2]), .inst_b(sum3_inb_ch2[2]), .inst_c(sum3_inc_ch2[2]), .inst_rnd(3'b000), .z_inst(sum3_out_ch2[2]));
//DW_fp_sum3_inst Fp_Sum3_ch2_0(.inst_a(sum3_ina_ch2[0]), .inst_b(sum3_inb_ch2[0]), .inst_c(sum3_inc_ch2[0]), .inst_rnd(3'b000), .z_inst(sum3_out_ch2[0]));
//DW_fp_sum3_inst Fp_Sum3_ch2_3(.inst_a(sum3_ina_ch2[3]), .inst_b(sum3_inb_ch2[3]), .inst_c(sum3_inc_ch2[3]), .inst_rnd(3'b000), .z_inst(sum3_out_ch2[3]));
//DW_fp_sum3_inst Fp_Sum3_ch2_1(.inst_a(sum3_ina_ch2[1]), .inst_b(sum3_inb_ch2[1]), .inst_c(sum3_inc_ch2[1]), .inst_rnd(3'b000), .z_inst(sum3_out_ch2[1]));

//=====================================================================
//                     Max pooling
//=====================================================================

reg [31:0] comp_ina_ch1 [0:1];
reg [31:0] comp_ina_ch2 [0:1];
reg [31:0] comp_inb_ch1 [0:1];
reg [31:0] comp_inb_ch2 [0:1];
reg [31:0] comp_res_ch1 [0:1];
reg [31:0] comp_res_ch2 [0:1];
reg [31:0] activate_in_ch1;
reg [31:0] activate_in_ch2;
reg [31:0] activate_res_ch1;
reg [31:0] activate_res_ch2;
reg [31:0] exp_ch1_reg;
reg [31:0] exp_ch2_reg;
reg [31:0] exp_recip_ch1_reg;
reg [31:0] exp_recip_ch2_reg;
reg [31:0] denom_ch1_reg;
reg [31:0] denom_ch2_reg;
reg [31:0] numer_ch1_reg;
reg [31:0] numer_ch2_reg;

//update conv reg for compairing
//always @(posedge clk or negedge rst_n) begin
//    if(!rst_n) begin 
//        for(integer i=0; i<6; i+=1) begin
//            for(integer j=0; j<6; j+=1) begin
//                conv_res1_fin_reg[i][j] <= 0;
//                conv_res2_fin_reg[i][j] <= 0;
//            end
//        end
//    end
//    else begin
//        case(round_cntr)
//            67: begin
//                conv_res1_fin_reg[0][] <= ;
//                conv_res2_fin_reg[i][j] <= 0;
//            end
//        endcase
//    end
//end

//in for compair
always @(*) begin
    case(round_cntr) 
        61: begin
            comp_ina_ch1[0] = conv_res1_reg[0][0];
            comp_inb_ch1[0] = conv_res1_reg[0][1];
            comp_ina_ch1[1] = comp_res_ch1[0];
            comp_inb_ch1[1] = max_pool1_reg[0][0];
            comp_ina_ch2[0] = conv_res2_reg[0][0];
            comp_inb_ch2[0] = conv_res2_reg[0][1];
            comp_ina_ch2[1] = comp_res_ch2[0];
            comp_inb_ch2[1] = max_pool2_reg[0][0];
        end
        62: begin
            comp_ina_ch1[0] = conv_res1_reg[0][2];
            comp_inb_ch1[0] = max_pool1_reg[0][0];
            comp_ina_ch1[1] = 0;
            comp_inb_ch1[1] = 0;
            comp_ina_ch2[0] = conv_res2_reg[0][2];
            comp_inb_ch2[0] = max_pool2_reg[0][0];
            comp_ina_ch2[1] = 0;
            comp_inb_ch2[1] = 0;
        end
        63: begin
            comp_ina_ch1[0] = conv_res1_reg[0][4];
            comp_inb_ch1[0] = conv_res1_reg[0][5];
            comp_ina_ch1[1] = comp_res_ch1[0];
            comp_inb_ch1[1] = max_pool1_reg[0][1];
            comp_ina_ch2[0] = conv_res2_reg[0][4];
            comp_inb_ch2[0] = conv_res2_reg[0][5];
            comp_ina_ch2[1] = comp_res_ch2[0];
            comp_inb_ch2[1] = max_pool2_reg[0][1];
        end
        64: begin
            comp_ina_ch1[0] = conv_res1_reg[1][0];
            comp_inb_ch1[0] = conv_res1_reg[1][1];
            comp_ina_ch1[1] = comp_res_ch1[0];
            comp_inb_ch1[1] = max_pool1_reg[0][0];
            comp_ina_ch2[0] = conv_res2_reg[1][0];
            comp_inb_ch2[0] = conv_res2_reg[1][1];
            comp_ina_ch2[1] = comp_res_ch2[0];
            comp_inb_ch2[1] = max_pool2_reg[0][0];
        end
        65: begin
            comp_ina_ch1[0] = conv_res1_reg[1][2];
            comp_inb_ch1[0] = max_pool1_reg[0][0];
            comp_ina_ch1[1] = conv_res1_reg[1][3];
            comp_inb_ch1[1] = max_pool1_reg[0][1];
            comp_ina_ch2[0] = conv_res2_reg[1][2];
            comp_inb_ch2[0] = max_pool2_reg[0][0];
            comp_ina_ch2[1] = conv_res2_reg[1][3];
            comp_inb_ch2[1] = max_pool2_reg[0][1];
        end
        66: begin
            comp_ina_ch1[0] = conv_res1_reg[1][4];
            comp_inb_ch1[0] = conv_res1_reg[1][5];
            comp_ina_ch1[1] = comp_res_ch1[0];
            comp_inb_ch1[1] = max_pool1_reg[0][1];
            comp_ina_ch2[0] = conv_res2_reg[1][4];
            comp_inb_ch2[0] = conv_res2_reg[1][5];
            comp_ina_ch2[1] = comp_res_ch2[0];
            comp_inb_ch2[1] = max_pool2_reg[0][1];
        end
        67: begin
            comp_ina_ch1[0] = conv_res1_reg[2][0];
            comp_inb_ch1[0] = conv_res1_reg[2][1];
            comp_ina_ch1[1] = comp_res_ch1[0];
            comp_inb_ch1[1] = max_pool1_reg[0][0];
            comp_ina_ch2[0] = conv_res2_reg[2][0];
            comp_inb_ch2[0] = conv_res2_reg[2][1];
            comp_ina_ch2[1] = comp_res_ch2[0];
            comp_inb_ch2[1] = max_pool2_reg[0][0];
        end
        68: begin
            comp_ina_ch1[0] = conv_res1_reg[2][2];
            comp_inb_ch1[0] = max_pool1_reg[0][0];
            comp_ina_ch1[1] = conv_res1_reg[2][3];
            comp_inb_ch1[1] = max_pool1_reg[0][1];
            comp_ina_ch2[0] = conv_res2_reg[2][2];
            comp_inb_ch2[0] = max_pool2_reg[0][0];
            comp_ina_ch2[1] = conv_res2_reg[2][3];
            comp_inb_ch2[1] = max_pool2_reg[0][1];
        end
        69: begin
            comp_ina_ch1[0] = conv_res1_reg[2][4];
            comp_inb_ch1[0] = conv_res1_reg[2][5];
            comp_ina_ch1[1] = comp_res_ch1[0];
            comp_inb_ch1[1] = max_pool1_reg[0][1];
            comp_ina_ch2[0] = conv_res2_reg[2][4];
            comp_inb_ch2[0] = conv_res2_reg[2][5];
            comp_ina_ch2[1] = comp_res_ch2[0];
            comp_inb_ch2[1] = max_pool2_reg[0][1];
        end
        70: begin
            comp_ina_ch1[0] = conv_res1_reg[3][0];
            comp_inb_ch1[0] = conv_res1_reg[3][1];
            comp_ina_ch1[1] = comp_res_ch1[0];
            comp_inb_ch1[1] = max_pool1_reg[1][0];
            comp_ina_ch2[0] = conv_res2_reg[3][0];
            comp_inb_ch2[0] = conv_res2_reg[3][1];
            comp_ina_ch2[1] = comp_res_ch2[0];
            comp_inb_ch2[1] = max_pool2_reg[1][0];
        end
        71: begin
            comp_ina_ch1[0] = conv_res1_reg[3][2];
            comp_inb_ch1[0] = max_pool1_reg[1][0];
            comp_ina_ch1[1] = 0;
            comp_inb_ch1[1] = 0;
            comp_ina_ch2[0] = conv_res2_reg[3][2];
            comp_inb_ch2[0] = max_pool2_reg[1][0];
            comp_ina_ch2[1] = 0;
            comp_inb_ch2[1] = 0;
        end
        72: begin
            comp_ina_ch1[0] = conv_res1_reg[3][4];
            comp_inb_ch1[0] = conv_res1_reg[3][5];
            comp_ina_ch1[1] = comp_res_ch1[0];
            comp_inb_ch1[1] = max_pool1_reg[1][1];
            comp_ina_ch2[0] = conv_res2_reg[3][4];
            comp_inb_ch2[0] = conv_res2_reg[3][5];
            comp_ina_ch2[1] = comp_res_ch2[0];
            comp_inb_ch2[1] = max_pool2_reg[1][1];
        end
        73: begin
            comp_ina_ch1[0] = conv_res1_reg[4][0];
            comp_inb_ch1[0] = conv_res1_reg[5][0];
            comp_ina_ch1[1] = comp_res_ch1[0];
            comp_inb_ch1[1] = max_pool1_reg[1][0];
            comp_ina_ch2[0] = conv_res2_reg[4][0];
            comp_inb_ch2[0] = conv_res2_reg[5][0];
            comp_ina_ch2[1] = comp_res_ch2[0];
            comp_inb_ch2[1] = max_pool2_reg[1][0];
        end
        74: begin
            comp_ina_ch1[0] = conv_res1_reg[4][1];
            comp_inb_ch1[0] = conv_res1_reg[5][1];
            comp_ina_ch1[1] = comp_res_ch1[0];
            comp_inb_ch1[1] = max_pool1_reg[1][0];
            comp_ina_ch2[0] = conv_res2_reg[4][1];
            comp_inb_ch2[0] = conv_res2_reg[5][1];
            comp_ina_ch2[1] = comp_res_ch2[0];
            comp_inb_ch2[1] = max_pool2_reg[1][0];
        end
        75: begin
            comp_ina_ch1[0] = conv_res1_reg[4][2];
            comp_inb_ch1[0] = conv_res1_reg[5][2];
            comp_ina_ch1[1] = comp_res_ch1[0];
            comp_inb_ch1[1] = max_pool1_reg[1][0];
            comp_ina_ch2[0] = conv_res2_reg[4][2];
            comp_inb_ch2[0] = conv_res2_reg[5][2];
            comp_ina_ch2[1] = comp_res_ch2[0];
            comp_inb_ch2[1] = max_pool2_reg[1][0];
        end
        76: begin
            comp_ina_ch1[0] = conv_res1_reg[4][3];
            comp_inb_ch1[0] = conv_res1_reg[5][3];
            comp_ina_ch1[1] = comp_res_ch1[0];
            comp_inb_ch1[1] = max_pool1_reg[1][1];
            comp_ina_ch2[0] = conv_res2_reg[4][3];
            comp_inb_ch2[0] = conv_res2_reg[5][3];
            comp_ina_ch2[1] = comp_res_ch2[0];
            comp_inb_ch2[1] = max_pool2_reg[1][1];
        end
        77: begin
            comp_ina_ch1[0] = conv_res1_reg[4][4];
            comp_inb_ch1[0] = conv_res1_reg[5][4];
            comp_ina_ch1[1] = comp_res_ch1[0];
            comp_inb_ch1[1] = max_pool1_reg[1][1];
            comp_ina_ch2[0] = conv_res2_reg[4][4];
            comp_inb_ch2[0] = conv_res2_reg[5][4];
            comp_ina_ch2[1] = comp_res_ch2[0];
            comp_inb_ch2[1] = max_pool2_reg[1][1];
        end
        78: begin
            comp_ina_ch1[0] = conv_res1_reg[4][5];
            comp_inb_ch1[0] = conv_res1_reg[5][5];
            comp_ina_ch1[1] = comp_res_ch1[0];
            comp_inb_ch1[1] = max_pool1_reg[1][1];
            comp_ina_ch2[0] = conv_res2_reg[4][5];
            comp_inb_ch2[0] = conv_res2_reg[5][5];
            comp_ina_ch2[1] = comp_res_ch2[0];
            comp_inb_ch2[1] = max_pool2_reg[1][1];
        end
        default: begin
            comp_ina_ch1[0] = 0; 
            comp_inb_ch1[0] = 0; 
            comp_ina_ch1[1] = 0; 
            comp_inb_ch1[1] = 0; 
            comp_ina_ch2[0] = 0; 
            comp_inb_ch2[0] = 0; 
            comp_ina_ch2[1] = 0; 
            comp_inb_ch2[1] = 0; 
        end
    endcase
end

//for recognizing exp and exp_recip
//always @(posedge clk or negedge rst_n) begin
//    if(!rst_n) begin
//        exp_ch1_reg <= 0;
//        exp_ch2_reg <= 0;
//        exp_recip_ch1_reg <= 0;
//        exp_recip_ch2_reg <= 0;
//    end
//    else begin
//        exp_ch1_reg <= exp_out_ch1;
//        exp_ch2_reg <= exp_out_ch2;
//        exp_recip_ch1_reg <= recip_exp_out_ch1;
//        exp_recip_ch2_reg <= recip_exp_out_ch2;
//    end
//end

//storing denominator and numerator
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        numer_ch1_reg <= 0;
        numer_ch2_reg <= 0;
        denom_ch1_reg <= 0;
        denom_ch2_reg <= 0;
    end
    else if(round_cntr == 69 || round_cntr == 70 || round_cntr == 76 || round_cntr == 79) begin
        numer_ch1_reg <= sub_out_ch1;
        numer_ch2_reg <= sub_out_ch2;
        denom_ch1_reg <= add_act_out_ch1;
        denom_ch2_reg <= add_act_out_ch2;
    end
    else begin
        numer_ch1_reg <= numer_ch1_reg;
        numer_ch2_reg <= numer_ch2_reg;
        denom_ch1_reg <= denom_ch1_reg;
        denom_ch2_reg <= denom_ch2_reg;
    end
end

//for storing activated result
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        for(integer i=0; i<2; i+=1) begin
            for(integer j=0; j<2; j+=1) begin
                activate_res_reg_ch1[i][j] <= 0;
                activate_res_reg_ch2[i][j] <= 0;
            end
        end
    end
    else begin
        case(round_cntr)
            70: begin 
                 activate_res_reg_ch1[0][0] <= activate_res_ch1;
                 activate_res_reg_ch2[0][0] <= activate_res_ch2;
            end
            71: begin
                 activate_res_reg_ch1[0][1] <= activate_res_ch1;
                 activate_res_reg_ch2[0][1] <= activate_res_ch2;
            end
            77: begin
                 activate_res_reg_ch1[1][0] <= activate_res_ch1;
                 activate_res_reg_ch2[1][0] <= activate_res_ch2;
            end
            80: begin
                 activate_res_reg_ch1[1][1] <= activate_res_ch1;
                 activate_res_reg_ch2[1][1] <= activate_res_ch2;
            end
            default: begin
                for(integer i=0; i<2; i+=1) begin
                    for(integer j=0; j<2; j+=1) begin
                        activate_res_reg_ch1[i][j] <= activate_res_reg_ch1[i][j];
                        activate_res_reg_ch2[i][j] <= activate_res_reg_ch2[i][j];
                    end
                end
            end
        endcase
    end
end

//updating max pool reg
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<2; i+=1) begin
            for(integer j=0; j<2; j+=1) begin
                max_pool1_reg[i][j] <= 0;
                max_pool2_reg[i][j] <= 0;
            end
        end
    end
    else begin
        case(round_cntr)
            0: begin
                for(integer i=0; i<2; i+=1) begin
                    for(integer j=0; j<2; j+=1) begin
                        max_pool1_reg[i][j] <= 0;
                        max_pool2_reg[i][j] <= 0;
                    end
                end
            end
            61: begin
                max_pool1_reg[0][0] <= comp_res_ch1[0];
                max_pool2_reg[0][0] <= comp_res_ch2[0];
                //max_pool1_reg[0][1] <= sum3_out_ch1[1];
                //max_pool2_reg[0][1] <= sum3_out_ch2[1];
            end
            62: begin
                max_pool1_reg[0][0] <= comp_res_ch1[0];
                max_pool1_reg[0][1] <= conv_res1_reg[0][3];
                max_pool2_reg[0][0] <= comp_res_ch2[0];
                max_pool2_reg[0][1] <= conv_res2_reg[0][3];
            end
            63: begin
                max_pool1_reg[0][1] <= comp_res_ch1[1];
                max_pool2_reg[0][1] <= comp_res_ch2[1];
            end
            64: begin
                max_pool1_reg[0][0] <= comp_res_ch1[1];
                max_pool2_reg[0][0] <= comp_res_ch2[1];
            end
            65: begin
                max_pool1_reg[0][0] <= comp_res_ch1[0];
                max_pool1_reg[0][1] <= comp_res_ch1[1];
                max_pool2_reg[0][0] <= comp_res_ch2[0];
                max_pool2_reg[0][1] <= comp_res_ch2[1];
            end
            66: begin
                max_pool1_reg[0][1] <= comp_res_ch1[1];
                max_pool2_reg[0][1] <= comp_res_ch2[1];
            end
            67: begin
                max_pool1_reg[0][0] <= comp_res_ch1[1];
                max_pool2_reg[0][0] <= comp_res_ch2[1];
            end
            68: begin
                max_pool1_reg[0][0] <= comp_res_ch1[0];
                max_pool1_reg[0][1] <= comp_res_ch1[1];
                max_pool2_reg[0][0] <= comp_res_ch2[0];
                max_pool2_reg[0][1] <= comp_res_ch2[1];
            end
            69: begin
                max_pool1_reg[0][1] <= comp_res_ch1[1];
                max_pool2_reg[0][1] <= comp_res_ch2[1];
            end
            70: begin
                max_pool1_reg[1][0] <= comp_res_ch1[0];
                max_pool2_reg[1][0] <= comp_res_ch2[0];
                //max_pool1_reg[1][1] <= sum3_out_ch1[1];
                //max_pool2_reg[1][1] <= sum3_out_ch2[1];
            end
            71: begin
                max_pool1_reg[1][0] <= comp_res_ch1[0];
                max_pool1_reg[1][1] <= conv_res1_reg[3][3];
                max_pool2_reg[1][0] <= comp_res_ch2[0];
                max_pool2_reg[1][1] <= conv_res2_reg[3][3];
            end
            72: begin
                max_pool1_reg[1][1] <= comp_res_ch1[1];
                max_pool2_reg[1][1] <= comp_res_ch2[1];
            end
            73: begin
                max_pool1_reg[1][0] <= comp_res_ch1[1];
                max_pool2_reg[1][0] <= comp_res_ch2[1];
            end
            74: begin
                max_pool1_reg[1][0] <= comp_res_ch1[1];
                max_pool2_reg[1][0] <= comp_res_ch2[1];
            end
            75: begin
                max_pool1_reg[1][0] <= comp_res_ch1[1];
                max_pool2_reg[1][0] <= comp_res_ch2[1];
            end
            76: begin
                max_pool1_reg[1][1] <= comp_res_ch1[1];
                max_pool2_reg[1][1] <= comp_res_ch2[1];
            end
            77: begin
                max_pool1_reg[1][1] <= comp_res_ch1[1];
                max_pool2_reg[1][1] <= comp_res_ch2[1];
            end
            78: begin
                max_pool1_reg[1][1] <= comp_res_ch1[1];
                max_pool2_reg[1][1] <= comp_res_ch2[1];
            end
            default: begin
                for(integer i=0; i<2; i+=1) begin
                    for(integer j=0; j<2; j+=1) begin
                        max_pool1_reg[i][j] <= max_pool1_reg[i][j];
                        max_pool2_reg[i][j] <= max_pool2_reg[i][j];
                    end
                end
            end
        endcase
        //$display("%d", round_cntr);
        //for(integer i=0; i<2; i+=1) begin
        //    $display("%f %f", float32_to_float64(max_pool2_reg[i][0]), float32_to_float64(max_pool2_reg[i][1]));
        //end
        //$display("");
    end
end

//in for activation(calculate exp)
always @(*) begin
    case(round_cntr) 
        69: begin
            activate_in_ch1 = max_pool1_reg[0][0];
            activate_in_ch2 = max_pool2_reg[0][0];
        end
        70: begin
            activate_in_ch1 = max_pool1_reg[0][1];
            activate_in_ch2 = max_pool2_reg[0][1];
        end
        76: begin
            activate_in_ch1 = max_pool1_reg[1][0];
            activate_in_ch2 = max_pool2_reg[1][0];
        end
        79: begin
            activate_in_ch1 = max_pool1_reg[1][1];
            activate_in_ch2 = max_pool2_reg[1][1];
        end
        default: begin
            activate_in_ch1 = 0;
            activate_in_ch2 = 0;
        end
    endcase
end

//input for div
always @(*) begin
    if(round_cntr == 70 || round_cntr == 71 || round_cntr == 77 || round_cntr == 80) begin
        div_ina_ch1 = numer_ch1_reg;
        div_inb_ch1 = denom_ch1_reg;
        div_ina_ch2 = numer_ch2_reg;
        div_inb_ch2 = denom_ch2_reg;
    end
    else if(round_cntr == 84)begin
        div_ina_ch1 = fc_exp_ch1_reg;
        div_inb_ch1 = softmax_denom_reg;
        div_ina_ch2 = 0;
        div_inb_ch2 = 0;
    end
    else if(round_cntr == 85)begin
        div_ina_ch1 = fc_exp_ch2_reg;
        div_inb_ch1 = softmax_denom_reg;
        div_ina_ch2 = 0;
        div_inb_ch2 = 0;
    end
    else if(round_cntr == 86)begin
        div_ina_ch1 = fc_exp_ch3_reg;
        div_inb_ch1 = softmax_denom_reg;
        div_ina_ch2 = 0;
        div_inb_ch2 = 0;
    end
    else begin
        div_ina_ch1 = 0;
        div_inb_ch1 = 0;
        div_ina_ch2 = 0;
        div_inb_ch2 = 0;
    end
end

//res for activate
always @(*) begin
    if(round_cntr == 70 || round_cntr == 71 || round_cntr == 77 || round_cntr == 80) begin 
        activate_res_ch1 = div_out_ch1;
        activate_res_ch2 = div_out_ch2;
    end
    else begin
        activate_res_ch1 = 0;
        activate_res_ch2 = 0;
    end
end

//activate for ch1
always @(*) begin
    if(round_cntr == 69 || round_cntr == 70 || round_cntr == 76 || round_cntr == 79) begin 
        if(opt_reg == 0) begin
            add_act_inb_ch1 = 32'h3f800000;//1 in IEEE 754
            sub_ina_ch1 = 32'h3f800000;
            sub_inb_ch1 = 32'h00000000;
        end
        else begin
            add_act_inb_ch1 = exp_out_ch1;//1 in IEEE 754
            sub_ina_ch1 = exp_out_ch1;
            sub_inb_ch1 = recip_exp_out_ch1;
        end
        add_act_ina_ch1 = recip_exp_out_ch1;
    end
    else begin
        add_act_inb_ch1 = 0; 
        sub_ina_ch1 = 0; 
        sub_inb_ch1 = 0; 
        add_act_ina_ch1 = 0; 
    end
end

//activate for ch2
always @(*) begin
    if(round_cntr == 69 || round_cntr == 70 || round_cntr == 76 || round_cntr == 79) begin 
        if(opt_reg == 0) begin
            add_act_inb_ch2 = 32'h3f800000;//1 in IEEE 754
            sub_ina_ch2 = 32'h3f800000;
            sub_inb_ch2 = 32'h00000000;
        end
        else begin
            add_act_inb_ch2 = exp_out_ch2;//1 in IEEE 754
            sub_ina_ch2 = exp_out_ch2;
            sub_inb_ch2 = recip_exp_out_ch2;
        end
        add_act_ina_ch2 = recip_exp_out_ch2;
    end
    else begin
        add_act_inb_ch2 = 0;
        sub_ina_ch2 = 0;
        sub_inb_ch2 = 0;
        add_act_ina_ch2 = 0;
    end
end

//in for exp
always @(*) begin
    if(round_cntr == 69 || round_cntr == 70 || round_cntr == 76 || round_cntr == 79) begin 
        exp_in_ch1 = activate_in_ch1;
        exp_in_ch2 = activate_in_ch2;
        exp_in_ch3 = 0;
    end
    else if(round_cntr == 83) begin
        exp_in_ch1 = fullcon_reg[0];
        exp_in_ch2 = fullcon_reg[1];
        exp_in_ch3 = fullcon_reg[2];
    end
    else begin
        exp_in_ch1 = 0;
        exp_in_ch2 = 0;
        exp_in_ch3 = 0;
    end
end

//in for recip
always @(*) begin
    if(round_cntr == 69 || round_cntr == 70 || round_cntr == 76 || round_cntr == 79) begin
        recip_exp_in_ch1 = exp_out_ch1;
        recip_exp_in_ch2 = exp_out_ch2;
    end
    else begin
        recip_exp_in_ch1 = 0;
        recip_exp_in_ch2 = 0;
    end
end


DW_fp_cmp_inst ch1_comp0 (.inst_a(comp_ina_ch1[0]), .inst_b(comp_inb_ch1[0]), .z1_inst(comp_res_ch1[0]), .inst_zctr(1'b0));
DW_fp_cmp_inst ch1_comp1 (.inst_a(comp_ina_ch1[1]), .inst_b(comp_inb_ch1[1]), .z1_inst(comp_res_ch1[1]), .inst_zctr(1'b0));
DW_fp_cmp_inst ch2_comp0 (.inst_a(comp_ina_ch2[0]), .inst_b(comp_inb_ch2[0]), .z1_inst(comp_res_ch2[0]), .inst_zctr(1'b0));
DW_fp_cmp_inst ch2_comp1 (.inst_a(comp_ina_ch2[1]), .inst_b(comp_inb_ch2[1]), .z1_inst(comp_res_ch2[1]), .inst_zctr(1'b0));

DW_fp_sub_inst Fp_sub_ch1(.inst_a(sub_ina_ch1), .inst_b(sub_inb_ch1), .z_inst(sub_out_ch1), .inst_rnd(3'b000));
DW_fp_exp_inst Fp_exp_ch1(.inst_a(exp_in_ch1), .z_inst(exp_out_ch1));
DW_fp_add_inst act_add_ch1(.inst_a(add_act_ina_ch1), .inst_b(add_act_inb_ch1), .z_inst(add_act_out_ch1), .inst_rnd(3'b000));
//DW_fp_mult_inst Fp_act_mult_ch1(.inst_a(mult_act_ina_ch1), .inst_b(mult_act_inb_ch1), .z_inst(mult_act_out_ch1), .inst_rnd(3'b000));
DW_fp_recip_inst Fp_recip_exp_ch1(.inst_a(recip_exp_in_ch1), .z_inst(recip_exp_out_ch1), .inst_rnd(3'b000));
//DW_fp_recip_inst Fp_recip_add_ch1(.inst_a(recip_add_in_ch1), .z_inst(recip_add_out_ch1), .inst_rnd(3'b000));

DW_fp_sub_inst Fp_sub_ch2(.inst_a(sub_ina_ch2), .inst_b(sub_inb_ch2), .z_inst(sub_out_ch2), .inst_rnd(3'b000));
DW_fp_exp_inst Fp_exp_ch2(.inst_a(exp_in_ch2), .z_inst(exp_out_ch2));
DW_fp_add_inst act_add_ch2(.inst_a(add_act_ina_ch2), .inst_b(add_act_inb_ch2), .z_inst(add_act_out_ch2), .inst_rnd(3'b000));
//DW_fp_mult_inst Fp_act_mult_ch2(.inst_a(mult_act_ina_ch2), .inst_b(mult_act_inb_ch2), .z_inst(mult_act_out_ch2), .inst_rnd(3'b000));
DW_fp_recip_inst Fp_recip_exp_ch2(.inst_a(recip_exp_in_ch2), .z_inst(recip_exp_out_ch2), .inst_rnd(3'b000));
//DW_fp_recip_inst Fp_recip_add_ch2(.inst_a(recip_add_in_ch2), .z_inst(recip_add_out_ch2), .inst_rnd(3'b000));

DW_fp_div_inst Fp_div_ch1 (.inst_a(div_ina_ch1), .inst_b(div_inb_ch1), .z_inst(div_out_ch1), .inst_rnd(3'b000));
DW_fp_div_inst Fp_div_ch2 (.inst_a(div_ina_ch2), .inst_b(div_inb_ch2), .z_inst(div_out_ch2), .inst_rnd(3'b000));

//Activator activate_ch1(.activate_in(activate_in_ch1), .opt(opt_reg), .activate_res(activate_res_ch1));
//Activator activate_ch2(.activate_in(activate_in_ch2), .opt(opt_reg), .activate_res(activate_res_ch2));


//=====================================================================
//                     Fully Connect
//=====================================================================

//fc mult reg
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<8; i+=1) begin
            fc_mult_res_reg_ch1[i] <= 0;
            fc_mult_res_reg_ch2[i] <= 0;
        end
    end
    else begin
        if(round_cntr == 78 || round_cntr == 79 || round_cntr == 81) begin
            for(integer i=0; i<8; i+=1) begin
                fc_mult_res_reg_ch1[i] <= mult_out_ch1[i];
                fc_mult_res_reg_ch2[i] <= mult_out_ch2[i];
            end
        end
        else begin
            for(integer i=0; i<8; i+=1) begin
                fc_mult_res_reg_ch1[i] <= fc_mult_res_reg_ch1[i];
                fc_mult_res_reg_ch2[i] <= fc_mult_res_reg_ch2[i];
            end
        end
    end
end

//fullcon reg
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<3; i+=1) begin
            fullcon_reg[i] <= 0;
        end
    end
    else begin
        case(round_cntr)
            0: begin
                for(integer i=0; i<3; i+=1) begin
                    fullcon_reg[i] <= 0;
                end
            end
            79, 80, 82: begin
                fullcon_reg[0] <= add_out_ch1[0];
                fullcon_reg[1] <= add_out_ch1[1];
                fullcon_reg[2] <= add_out_ch2[0];
            end
            default: begin
                fullcon_reg[0] <= fullcon_reg[0];
                fullcon_reg[1] <= fullcon_reg[1];
                fullcon_reg[2] <= fullcon_reg[2];
            end
        endcase
        //$display("%d", round_cntr);
        //for(integer i=0; i<3; i+=1) begin
        //    $display("%f", float32_to_float64(fullcon_reg[i]));
        //end
        //$display("");
    end
end


//=====================================================================
//                     Output & Softmax
//=====================================================================


always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        fc_exp_ch1_reg <= 0;
        fc_exp_ch2_reg <= 0;
        fc_exp_ch3_reg <= 0;
    end
    else begin
        if(round_cntr == 83) begin
            fc_exp_ch1_reg <= exp_out_ch1;
            fc_exp_ch2_reg <= exp_out_ch2;
            fc_exp_ch3_reg <= exp_out_ch3;
        end
        else if(round_cntr >= 84 && round_cntr <= 86) begin
            fc_exp_ch1_reg <= fc_exp_ch1_reg;
            fc_exp_ch2_reg <= fc_exp_ch2_reg;
            fc_exp_ch3_reg <= fc_exp_ch3_reg;
        end
        else begin
            fc_exp_ch1_reg <= 0;
            fc_exp_ch2_reg <= 0;
            fc_exp_ch3_reg <= 0;
        end
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        softmax_denom_reg <= 0;
    else begin
        if(round_cntr == 83)
            softmax_denom_reg <= sum4_out_ch1[0];
        else if(round_cntr >= 84 && round_cntr <= 86)
            softmax_denom_reg <= softmax_denom_reg;
        else 
            softmax_denom_reg <= 0;
    end
end


always @(*) begin
    if(round_cntr >= 84 && round_cntr <= 86)
        out_valid <= 1;
    else
        out_valid <= 0;
end

always @(*) begin
    if(round_cntr >= 84 && round_cntr <= 86) 
        out <= div_out_ch1;
    else
        out <= 0;
end

DW_fp_exp_inst Fp_exp_ch3(.inst_a(exp_in_ch3), .z_inst(exp_out_ch3));

//=====================================================================
//                     For debug
//=====================================================================

//function real float32_to_float64(input [31:0] single); begin
//   reg sign;
//   reg [7:0] exponent_single;
//   reg [22:0] mantissa_single;
//   reg [10:0] exponent_double;
//   reg [51:0] mantissa_double;
//   reg [63:0] double_bits;
//   
//       // Extract sign, exponent, and mantissa from the single-precision float
//       sign = single[31];                // Sign bit
//       exponent_single = single[30:23];  // Exponent
//       mantissa_single = single[22:0];   // Mantissa
//       
//       // Handle special cases: NaN, Infinity, Zero, etc.
//       if (exponent_single == 8'hFF) begin
//           exponent_double = 11'h7FF;  // Set double exponent to all 1s (NaN or Infinity)
//           mantissa_double = {mantissa_single, 29'b0};  // Extend mantissa
//       end else if (exponent_single == 8'h00) begin
//           exponent_double = 11'h000;  // Zero or subnormal
//           mantissa_double = {mantissa_single, 29'b0};  // Extend mantissa
//       end else begin
//           // Normal case: Adjust the exponent by adding the bias difference (1023 - 127 = 896)
//           exponent_double = exponent_single + 11'd896;
//           // Extend the mantissa by adding 29 zeros at the end
//           mantissa_double = {mantissa_single, 29'b0};
//       end
//
//       // Combine the sign, exponent, and mantissa to form the 64-bit double-precision number
//       double_bits = {sign, exponent_double, mantissa_double};
//
//       // Convert the 64-bit double_bits into a real (double-precision float)
//       float32_to_float64 = $bitstoreal(double_bits);
//
//end endfunction

endmodule

//module Activator(
//    input [31:0] activate_in,
//    input opt,
//    output reg [31:0] activate_res
//);
//    reg [31:0] add_ina;
//    reg [31:0] add_inb;
//    reg [31:0] add_out;
//    reg [31:0] recip_exp_in;
//    reg [31:0] recip_exp_out;
//    reg [31:0] recip_add_in;
//    reg [31:0] recip_add_out;
//    reg [31:0] mult_ina;
//    reg [31:0] mult_inb;
//    reg [31:0] mult_out;
//    reg [31:0] sub_ina;
//    reg [31:0] sub_inb;
//    reg [31:0] sub_out;
//    reg [31:0] exp_in;
//    reg [31:0] exp_out;
//
//    always @(*) begin
//        if(opt == 0) begin
//            add_inb = 32'h3f800000;//1 in IEEE 754
//            mult_inb = 32'h3f800000;
//            sub_ina = 32'h00000000;
//            sub_inb = 32'h00000000;
//        end
//        else begin
//            add_inb = exp_out;//1 in IEEE 754
//            mult_inb = sub_out;
//            sub_ina = exp_out;
//            sub_inb = recip_exp_out;
//        end
//        add_ina = recip_exp_out;
//        exp_in = activate_in;
//        recip_exp_in = exp_out;
//        recip_add_in = add_out;
//        mult_ina = recip_add_out;
//        activate_res = mult_out;
//    end
//
//    DW_fp_sub_inst Fp_sub(.inst_a(sub_ina), .inst_b(sub_inb), .z_inst(sub_out), .inst_rnd(3'b000));
//    DW_fp_add_inst Fp_add(.inst_a(add_ina), .inst_b(add_inb), .z_inst(add_out), .inst_rnd(3'b000));
//    DW_fp_exp_inst Fp_exp(.inst_a(exp_in), .z_inst(exp_out));
//    DW_fp_mult_inst Fp_mult(.inst_a(mult_ina), .inst_b(mult_inb), .z_inst(mult_out), .inst_rnd(3'b000));
//    DW_fp_recip_inst Fp_recip_exp(.inst_a(recip_exp_in), .z_inst(recip_exp_out), .inst_rnd(3'b000));
//    DW_fp_recip_inst Fp_recip_add(.inst_a(recip_add_in), .z_inst(recip_add_out), .inst_rnd(3'b000));
//
//endmodule

module DW_fp_mult_inst( inst_a, inst_b, inst_rnd, z_inst, status_inst );
parameter inst_sig_width = 23;
parameter inst_exp_width = 8;
parameter inst_ieee_compliance = 0;
parameter inst_arch_type = 0;
parameter inst_arch = 0;
parameter inst_faithful_round = 0;


    input [inst_sig_width+inst_exp_width : 0] inst_a;
    input [inst_sig_width+inst_exp_width : 0] inst_b;
    input [2 : 0] inst_rnd;
    output [inst_sig_width+inst_exp_width : 0] z_inst;
    output [7 : 0] status_inst;

    // Instance of DW_fp_mult
    DW_fp_mult #(inst_sig_width, inst_exp_width, inst_ieee_compliance)
    U1 ( .a(inst_a), .b(inst_b), .rnd(inst_rnd), .z(z_inst), .status(status_inst) );
endmodule

module DW_fp_cmp_inst( inst_a, inst_b, inst_zctr, aeqb_inst, altb_inst,
agtb_inst, unordered_inst, z0_inst, z1_inst, status0_inst,
status1_inst );
parameter inst_sig_width = 23;
parameter inst_exp_width = 8;
parameter inst_ieee_compliance = 0;
parameter inst_arch_type = 0;
parameter inst_arch = 0;
parameter inst_faithful_round = 0;

    input [inst_sig_width+inst_exp_width : 0] inst_a;
    input [inst_sig_width+inst_exp_width : 0] inst_b;
    input inst_zctr;
    output aeqb_inst;
    output altb_inst;
    output agtb_inst;
    output unordered_inst;
    output [inst_sig_width+inst_exp_width : 0] z0_inst;
    output [inst_sig_width+inst_exp_width : 0] z1_inst;
    output [7 : 0] status0_inst;
    output [7 : 0] status1_inst;

    // Instance of DW_fp_cmp
    DW_fp_cmp #(inst_sig_width, inst_exp_width, inst_ieee_compliance)
    U1 ( .a(inst_a), .b(inst_b), .zctr(inst_zctr), .aeqb(aeqb_inst),
    .altb(altb_inst), .agtb(agtb_inst), .unordered(unordered_inst),
    .z0(z0_inst), .z1(z1_inst), .status0(status0_inst),
    .status1(status1_inst) );
endmodule

module DW_fp_add_inst( inst_a, inst_b, inst_rnd, z_inst, status_inst );
parameter inst_sig_width = 23;
parameter inst_exp_width = 8;
parameter inst_ieee_compliance = 0;
parameter inst_arch_type = 0;
parameter inst_arch = 0;
parameter inst_faithful_round = 0;

    input [inst_sig_width+inst_exp_width : 0] inst_a;
    input [inst_sig_width+inst_exp_width : 0] inst_b;
    input [2 : 0] inst_rnd;
    output [inst_sig_width+inst_exp_width : 0] z_inst;
    output [7 : 0] status_inst;

    // Instance of DW_fp_add
    DW_fp_add #(inst_sig_width, inst_exp_width, inst_ieee_compliance)
    U1 ( .a(inst_a), .b(inst_b), .rnd(inst_rnd), .z(z_inst), .status(status_inst) );
endmodule

module DW_fp_exp_inst( inst_a, z_inst, status_inst );
parameter inst_sig_width = 23;
parameter inst_exp_width = 8;
parameter inst_ieee_compliance = 0;
parameter inst_arch_type = 0;
parameter inst_arch = 0;
parameter inst_faithful_round = 0;

    input [inst_sig_width+inst_exp_width : 0] inst_a;
    output [inst_sig_width+inst_exp_width : 0] z_inst;
    output [7 : 0] status_inst;
    // Instance of DW_fp_exp
    DW_fp_exp #(inst_sig_width, inst_exp_width, inst_ieee_compliance, inst_arch) U1 (
    .a(inst_a),
    .z(z_inst),
    .status(status_inst) );
endmodule

module DW_fp_sum3_inst( inst_a, inst_b, inst_c, inst_rnd, z_inst,
status_inst );
parameter inst_sig_width = 23;
parameter inst_exp_width = 8;
parameter inst_ieee_compliance = 0;
parameter inst_arch_type = 0;
parameter inst_arch = 0;
parameter inst_faithful_round = 0;


    input [inst_sig_width+inst_exp_width : 0] inst_a;
    input [inst_sig_width+inst_exp_width : 0] inst_b;
    input [inst_sig_width+inst_exp_width : 0] inst_c;
    input [2 : 0] inst_rnd;
    output [inst_sig_width+inst_exp_width : 0] z_inst;
    output [7 : 0] status_inst;
    // Instance of DW_fp_sum3
    DW_fp_sum3 #(inst_sig_width, inst_exp_width, inst_ieee_compliance, inst_arch_type)
    U1 (
    .a(inst_a),
    .b(inst_b),
    .c(inst_c),
    .rnd(inst_rnd),
    .z(z_inst),
    .status(status_inst) );
endmodule

module DW_fp_recip_inst( inst_a, inst_rnd, z_inst, status_inst );
parameter inst_sig_width = 23;
parameter inst_exp_width = 8;
parameter inst_ieee_compliance = 0;
parameter inst_arch_type = 0;
parameter inst_arch = 0;
parameter inst_faithful_round = 0;

   
    input [inst_sig_width+inst_exp_width : 0] inst_a;
    input [2 : 0] inst_rnd;
    output [inst_sig_width+inst_exp_width : 0] z_inst;
    output [7 : 0] status_inst;
    // Instance of DW_fp_recip
    DW_fp_recip #(inst_sig_width, inst_exp_width, inst_ieee_compliance,
    inst_faithful_round) U1 (
    .a(inst_a),
    .rnd(inst_rnd),
    .z(z_inst),
    .status(status_inst) );
endmodule

module DW_fp_sub_inst( inst_a, inst_b, inst_rnd, z_inst, status_inst );
parameter inst_sig_width = 23;
parameter inst_exp_width = 8;
parameter inst_ieee_compliance = 0;
parameter inst_arch_type = 0;
parameter inst_arch = 0;
parameter inst_faithful_round = 0;


    input [inst_sig_width+inst_exp_width : 0] inst_a;
    input [inst_sig_width+inst_exp_width : 0] inst_b;
    input [2 : 0] inst_rnd;
    output [inst_sig_width+inst_exp_width : 0] z_inst;
    output [7 : 0] status_inst;
    // Instance of DW_fp_sub
    DW_fp_sub #(inst_sig_width, inst_exp_width, inst_ieee_compliance)
    U1 ( .a(inst_a), .b(inst_b), .rnd(inst_rnd), .z(z_inst), .status(status_inst) );
endmodule

module DW_fp_div_inst( inst_a, inst_b, inst_rnd, z_inst, status_inst );
parameter inst_sig_width = 23;
parameter inst_exp_width = 8;
parameter inst_ieee_compliance = 0;
parameter inst_arch_type = 0;
parameter inst_arch = 0;
parameter inst_faithful_round = 0;

    
    input [inst_sig_width+inst_exp_width : 0] inst_a;
    input [inst_sig_width+inst_exp_width : 0] inst_b;
    input [2 : 0] inst_rnd;
    output [inst_sig_width+inst_exp_width : 0] z_inst;
    output [7 : 0] status_inst;
    // Instance of DW_fp_div
    DW_fp_div #(inst_sig_width, inst_exp_width, inst_ieee_compliance, inst_faithful_round) U1
    ( .a(inst_a), .b(inst_b), .rnd(inst_rnd), .z(z_inst), .status(status_inst)
    );
endmodule

module DW_fp_sum4_inst( inst_a, inst_b, inst_c, inst_d, inst_rnd,
z_inst, status_inst );
    parameter inst_sig_width = 23;
    parameter inst_exp_width = 8;
    parameter inst_ieee_compliance = 0;
    parameter inst_arch_type = 0;
    
    input [inst_sig_width+inst_exp_width : 0] inst_a;
    input [inst_sig_width+inst_exp_width : 0] inst_b;
    input [inst_sig_width+inst_exp_width : 0] inst_c;
    input [inst_sig_width+inst_exp_width : 0] inst_d;
    input [2 : 0] inst_rnd;
    output [inst_sig_width+inst_exp_width : 0] z_inst;
    output [7 : 0] status_inst;
    // Instance of DW_fp_sum4
    DW_fp_sum4 #(inst_sig_width, inst_exp_width, inst_ieee_compliance, inst_arch_type)
    U1 (
    .a(inst_a),
    .b(inst_b),
    .c(inst_c),
    .d(inst_d),
    .rnd(inst_rnd),
    .z(z_inst),
    .status(status_inst) );
endmodule

