//############################################################################
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//    (C) Copyright System Integration and Silicon Implementation Laboratory
//    All Right Reserved
//		Date		: 2024/9
//		Version		: v1.0
//   	File Name   : MDC.v
//   	Module Name : MDC
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//############################################################################

//synopsys translate_off
`include "HAMMING_IP.v"
//synopsys translate_on

module MDC(
    // Input signals
    clk,
	rst_n,
	in_valid,
    in_data, 
	in_mode,
    // Output signals
    out_valid, 
	out_data
);

// ===============================================================
// Input & Output Declaration
// ===============================================================
input clk, rst_n, in_valid;
input [8:0] in_mode;
input [14:0] in_data;

output reg out_valid;
output reg [206:0] out_data;


//===============================================================
//                      Parameter
//===============================================================

parameter IDLE = 3'd0;
parameter TWO = 3'd1;
parameter THREE = 3'd2;
parameter FOUR = 3'd3;



//===============================================================
//                      Regs
//===============================================================
reg [2:0] current_state, next_state;
reg [4:0] mode_decode, mode_decode_reg;
reg signed [10:0] data_decode, data_decode_reg;
reg [4:0] cntr;

reg signed [10:0] data_reg [0:15];
//11*11 mult(23)
reg signed [21:0] mult_two_out_reg [0:11];



//23-23 sub(24)
reg signed [22:0] sub_reg_05_14;
reg signed [22:0] sub_reg_16_25;
reg signed [22:0] sub_reg_27_36;
reg signed [22:0] sub_reg_49_58;
reg signed [22:0] sub_reg_510_69;
reg signed [22:0] sub_reg_611_710;
reg signed [22:0] sub_reg_813_912;
reg signed [22:0] sub_reg_914_1013;
reg signed [22:0] sub_reg_1015_1114;

reg signed [22:0] sub_reg_06_24;
reg signed [22:0] sub_reg_17_35;
reg signed [22:0] sub_reg_410_68;
reg signed [22:0] sub_reg_511_79;

reg signed [22:0] sub_reg_07_34;



//11*23 mult(32)
reg signed [32:0] mult_three_out_reg [0:1];


//3x3 determinant result(38)
reg signed [34:0] det3_reg_1;
reg signed [34:0] det3_reg_2;
reg signed [34:0] det3_reg_3;
reg signed [34:0] det3_reg_4;

//38*11 mult result(50)
reg signed [44:0] mult_four_out_reg;

//4*4 determinant result(53)
reg signed [46:0] det4_reg;


//stealing cycle
reg signed [22:0] sub_wire_1015_1114;
reg signed [34:0] det3_wire_4;
reg signed [46:0] det4_wire;

reg signed [32:0] mult_wire_9_2367;
reg signed [32:0] mult_wire_10_1357;
reg signed [32:0] mult_wire_11_1256;

reg signed [21:0] mult_wire_06;
reg signed [21:0] mult_wire_16;
reg signed [21:0] mult_wire_17;
reg signed [21:0] mult_wire_27;


//try sharing
reg signed [10:0] mult_two_in_a[0:2];
reg signed [10:0] mult_two_in_b[0:2];
reg signed [21:0] mult_two_out[0:2];

reg signed [10:0] mult_three_in_a[0:2];
reg signed [22:0] mult_three_in_b[0:2];
reg signed [32:0] mult_three_out[0:2];

reg signed [10:0] mult_four_in_a;
reg signed [34:0] mult_four_in_b;
reg signed [44:0] mult_four_out;

reg signed [21:0] sub_two_in_a [0:1];
reg signed [21:0] sub_two_in_b [0:1];
reg signed [22:0] sub_two_out [0:1];

reg signed [32:0] sub_three_in_a [0:1];
reg signed [34:0] sub_three_in_b [0:1];
reg signed [34:0] sub_three_out [0:1];

reg signed [32:0] sum_three_in_a [0:1];
reg signed [34:0] sum_three_in_b [0:1];
reg signed [34:0] sum_three_out [0:1];

//===============================================================
//                        State
//===============================================================
always @(posedge clk or negedge rst_n) begin
    if(!rst_n)
        current_state <= IDLE;
    else
        current_state <= next_state;
end

always @(*) begin
    case (current_state)
        IDLE: begin
            if(in_valid) begin
                case(mode_decode)
                    5'b00100: next_state = TWO;
                    5'b00110: next_state = THREE;
                    5'b10110: next_state = FOUR;
                    default: next_state = 3'bxxx;
                endcase
            end
            else
                next_state = IDLE;
        end
        TWO: begin
            if(cntr == 16)
                next_state = IDLE;
            else
                next_state = TWO;
        end
        THREE: begin
            if(cntr == 16)
                next_state = IDLE;
            else
                next_state = THREE;
        end
        FOUR: begin
            if(cntr == 16)
                next_state = IDLE;
            else
                next_state = FOUR;
        end
        default: next_state = 3'bxxx;
    endcase

end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        cntr <= 0;
    else if(current_state == TWO || current_state == THREE || current_state == FOUR) begin
        if(cntr > 15)
            cntr <= 0;
        else 
            cntr <= cntr + 1;
    end
    else
        cntr <= 0;
end

//===============================================================
//                      Hamming
//===============================================================
//mode decoding
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        mode_decode_reg <= 0;
    else if(in_valid)
        mode_decode_reg <= mode_decode;
    else
        mode_decode_reg <= mode_decode_reg;
end

//data decoding
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        data_decode_reg <= 0;
    else if(in_valid)
        data_decode_reg <= data_decode;
    else
        data_decode_reg <= data_decode_reg;
end

HAMMING_IP  #(.IP_BIT(5))  Hamming_mode(.IN_code(in_mode), .OUT_code(mode_decode)); 
HAMMING_IP  #(.IP_BIT(11)) Hamming_data(.IN_code(in_data), .OUT_code(data_decode)); 

//===============================================================
//                      Determinant
//===============================================================

//for data
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<16; i+=1) begin
            data_reg[i] <= 0;
        end
    end
    else begin
        case(current_state)
            IDLE: begin
                if(in_valid)
                    data_reg[0] <= data_decode;
                else
                    data_reg[0] <= 0;
            end
            TWO, THREE, FOUR: begin
                case(cntr)
                    0: data_reg[1] <= data_decode;
                    1: data_reg[2] <= data_decode;
                    2: data_reg[3] <= data_decode;
                    3: data_reg[4] <= data_decode;
                    4: data_reg[5] <= data_decode;
                    5: data_reg[6] <= data_decode;
                    6: data_reg[7] <= data_decode;
                    7: data_reg[8] <= data_decode;
                    8: data_reg[9] <= data_decode;
                    9: data_reg[10] <= data_decode;
                    10: data_reg[11] <= data_decode;
                    11: data_reg[12] <= data_decode;
                    12: data_reg[13] <= data_decode;
                    13: data_reg[14] <= data_decode;
                    14: data_reg[15] <= data_decode;
                    default: begin
                        for(integer i=0; i<16; i+=1) begin
                            data_reg[i] <= data_reg[i];
                        end
                    end
                endcase
            end
            default: begin
                for(integer i=0; i<16; i+=1) begin
                    data_reg[i] <= 0;
                end
            end
        endcase
    end
end


//for 3*3 determinant
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        det3_reg_1 <= 0;
        det3_reg_2 <= 0;
        det3_reg_3 <= 0;
        det3_reg_4 <= 0;
    end
    else begin
        case(current_state)
            THREE: begin
                case(cntr)
                    9: begin
                        det3_reg_1 <= mult_three_out_reg[0];
                    end
                    10: begin
                        det3_reg_1 <= sub_three_out[0];
                        det3_reg_2 <= mult_three_out_reg[1];
                    end
                    11: begin
                        det3_reg_1 <= sum_three_out[0];
                        det3_reg_2 <= sub_three_out[0];
                    end
                    12: begin
                        det3_reg_2 <= sum_three_out[0];
                    end
                    13: begin
                        det3_reg_3 <= mult_three_out_reg[0];
                    end
                    14: begin
                        det3_reg_3 <= sub_three_out[0];
                        det3_reg_4 <= mult_three_out_reg[1];
                    end
                    15: begin
                        det3_reg_3 <= sum_three_out[0];
                        det3_reg_4 <= sub_three_out[0];
                    end
                    16: begin
                        det3_reg_4 <= det3_wire_4;
                    end
                    default: begin
                        det3_reg_1 <= det3_reg_1;
                        det3_reg_2 <= det3_reg_2;
                        det3_reg_3 <= det3_reg_3;
                        det3_reg_4 <= det3_reg_4;
                    end
                endcase
            end
            FOUR: begin
                case(cntr)
                    8: begin
                        det3_reg_2 <= mult_three_out[1];
                        det3_reg_4 <= mult_three_out[0];
                    end
                    9: begin
                        det3_reg_3 <= mult_three_out_reg[0];

                        det3_reg_1 <= mult_three_out[1];
                        det3_reg_4 <= sub_three_out[0];
                    end
                    10: begin
                        det3_reg_1 <= sub_three_out[0];
                        det3_reg_3 <= sub_three_out[1];
                        det3_reg_4 <= sum_three_out[0];
                    end
                    11: begin
                        det3_reg_1 <= sum_three_out[0];
                        det3_reg_2 <= sub_three_out[0];
                    end
                    12: begin
                        det3_reg_2 <= sum_three_out[0];

                        det3_reg_3 <= sum_three_out[1];
                    end
                    default: begin
                        det3_reg_1 <= det3_reg_1;
                        det3_reg_2 <= det3_reg_2;
                        det3_reg_3 <= det3_reg_3;
                        det3_reg_4 <= det3_reg_4;
                    end
                endcase
            end
            default: begin
                det3_reg_1 <= 0;
                det3_reg_2 <= 0;
                det3_reg_3 <= 0;
                det3_reg_4 <= 0;
            end
        endcase
    end
end

//for 4*4 determinant
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) 
        det4_reg <= 0;
    else begin
        case(current_state)
            FOUR: begin
                case(cntr)
                    13: det4_reg <= 0 - mult_four_out_reg;
                    14: det4_reg <= det4_reg + mult_four_out_reg;
                    15: det4_reg <= det4_reg - mult_four_out_reg;
                    16: det4_reg <= det4_wire;
                    default: det4_reg <= det4_reg;
                endcase
            end
            default: begin
                det4_reg <= 0;
            end
        endcase
    end
end


//===============================================================
//                       Sharing
//===============================================================


//two mult ina
always @(*) begin
    mult_two_in_a[0] = data_reg[0];
    mult_two_in_a[1] = data_reg[2];
    mult_two_in_a[2] = data_reg[3];

    case(current_state) 
        TWO: begin
            case(cntr)
                4: begin
                    mult_two_in_a[0] = data_reg[1];
                end
                5: begin
                    mult_two_in_a[0] = data_reg[0];
                    mult_two_in_a[1] = data_reg[2];
                end
                6: begin
                    mult_two_in_a[0] = data_reg[1];
                    mult_two_in_a[1] = data_reg[3];
                end
                7: begin
                    mult_two_in_a[0] = data_reg[2];
                end
                8: begin
                    mult_two_in_a[0] = data_reg[5];
                end
                9: begin
                    mult_two_in_a[0] = data_reg[4];
                    mult_two_in_a[1] = data_reg[6];
                end
                10: begin
                    mult_two_in_a[0] = data_reg[5];
                    mult_two_in_a[1] = data_reg[7];
                end
                11: begin
                    mult_two_in_a[0] = data_reg[6];
                end
                12: begin
                    mult_two_in_a[0] = data_reg[9];
                end
                13: begin
                    mult_two_in_a[0] = data_reg[8];
                    mult_two_in_a[1] = data_reg[10];
                end
                14: begin
                    mult_two_in_a[0] = data_reg[9];
                    mult_two_in_a[1] = data_reg[11];
                end
                15: begin
                    mult_two_in_a[0] = data_reg[10];
                end
                default: begin
                    mult_two_in_a[0] = 0;
                    mult_two_in_a[1] = 0;
                    mult_two_in_a[2] = 0;
                end
            endcase
        end
        THREE: begin
            case(cntr)
                4: begin
                    mult_two_in_a[0] = data_reg[1];
                    mult_two_in_a[1] = data_reg[2];
                end
                5: begin
                    mult_two_in_a[0] = data_reg[0];
                    mult_two_in_a[1] = data_reg[2];
                    mult_two_in_a[2] = data_reg[3];
                end
                6: begin
                    mult_two_in_a[0] = data_reg[0];
                    mult_two_in_a[1] = data_reg[1];
                    mult_two_in_a[2] = data_reg[3];
                end
                7: begin
                    mult_two_in_a[0] = data_reg[1];
                    mult_two_in_a[1] = data_reg[2];
                end
                8: begin
                    mult_two_in_a[0] = data_reg[5];
                    mult_two_in_a[1] = data_reg[6];
                end
                9: begin
                    mult_two_in_a[0] = data_reg[4];
                    mult_two_in_a[1] = data_reg[6];
                    mult_two_in_a[2] = data_reg[7];
                end
                10: begin
                    mult_two_in_a[0] = data_reg[4];
                    mult_two_in_a[1] = data_reg[5];
                    mult_two_in_a[2] = data_reg[7];
                end
                11: begin
                    mult_two_in_a[0] = data_reg[5];
                    mult_two_in_a[1] = data_reg[6];
                end
                default: begin
                    mult_two_in_a[0] = 0;
                    mult_two_in_a[1] = 0;
                    mult_two_in_a[2] = 0;
                end
            endcase
        end
        FOUR: begin
            case(cntr)
                4: begin
                    mult_two_in_a[0] = data_reg[1];
                    mult_two_in_a[1] = data_reg[2];
                    mult_two_in_a[2] = data_reg[3];
                end
                5: begin
                    mult_two_in_a[0] = data_reg[0];
                    mult_two_in_a[1] = data_reg[2];
                    mult_two_in_a[2] = data_reg[3];
                end
                6: begin
                    mult_two_in_a[0] = data_reg[0];
                    mult_two_in_a[1] = data_reg[1];
                    mult_two_in_a[2] = data_reg[3];
                end
                7: begin
                    mult_two_in_a[0] = data_reg[0];
                    mult_two_in_a[1] = data_reg[1];
                    mult_two_in_a[2] = data_reg[2];
                end
                default: begin
                    mult_two_in_a[0] = 0;
                    mult_two_in_a[1] = 0;
                    mult_two_in_a[2] = 0;
                end
            endcase
        end
        default: begin
            mult_two_in_a[0] = 0;
            mult_two_in_a[1] = 0;
            mult_two_in_a[2] = 0;
        end
    endcase
end

//two mult inb
always @(*) begin
    mult_two_in_b[0] = 0;
    mult_two_in_b[1] = 0;
    mult_two_in_b[2] = 0;

    case(current_state) 
        TWO: begin
            case(cntr)
                4: begin
                    mult_two_in_b[0] = data_reg[4];
                end
                5: begin
                    mult_two_in_b[0] = data_reg[5];
                    mult_two_in_b[1] = data_reg[5];
                end
                6: begin
                    mult_two_in_b[0] = data_reg[6];
                    mult_two_in_b[1] = data_reg[6];
                end
                7: begin
                    mult_two_in_b[0] = data_reg[7];
                end
                8: begin
                    mult_two_in_b[0] = data_reg[8];
                end
                9: begin
                    mult_two_in_b[0] = data_reg[9];
                    mult_two_in_b[1] = data_reg[9];
                end
                10: begin
                    mult_two_in_b[0] = data_reg[10];
                    mult_two_in_b[1] = data_reg[10];
                end
                11: begin
                    mult_two_in_b[0] = data_reg[11];
                end
                12: begin
                    mult_two_in_b[0] = data_reg[12];
                end
                13: begin
                    mult_two_in_b[0] = data_reg[13];
                    mult_two_in_b[1] = data_reg[13];
                end
                14: begin
                    mult_two_in_b[0] =  data_reg[14];
                    mult_two_in_b[1] = data_reg[14];
                end
                15: begin
                    mult_two_in_b[0] = data_reg[15];
                end
                default: begin
                    mult_two_in_b[0] = 0;
                    mult_two_in_b[1] = 0;
                    mult_two_in_b[2] = 0;
                end
            endcase
        end
        THREE: begin
            case(cntr)
                4: begin
                    mult_two_in_b[0] = data_reg[4];
                    mult_two_in_b[1] = data_reg[4];
                end
                5: begin
                    mult_two_in_b[0] = data_reg[5];
                    mult_two_in_b[1] = data_reg[5];
                    mult_two_in_b[2] = data_reg[5];
                end
                6: begin
                    mult_two_in_b[0] = data_reg[6];
                    mult_two_in_b[1] = data_reg[6];
                    mult_two_in_b[2] = data_reg[6];
                end
                7: begin
                    mult_two_in_b[0] = data_reg[7];
                    mult_two_in_b[1] = data_reg[7];
                end
                8: begin
                    mult_two_in_b[0] = data_reg[8];
                    mult_two_in_b[1] = data_reg[8];
                end
                9: begin
                    mult_two_in_b[0] = data_reg[9];
                    mult_two_in_b[1] = data_reg[9];
                    mult_two_in_b[2] = data_reg[9];
                end
                10: begin
                    mult_two_in_b[0] = data_reg[10];
                    mult_two_in_b[1] = data_reg[10];
                    mult_two_in_b[2] = data_reg[10];
                end
                11: begin
                    mult_two_in_b[0] = data_reg[11];
                    mult_two_in_b[1] = data_reg[11];
                end
                default: begin
                    mult_two_in_b[0] = 0;
                    mult_two_in_b[1] = 0;
                    mult_two_in_b[2] = 0;
                end
            endcase
        end
        FOUR: begin
            case(cntr)
                4: begin
                    mult_two_in_b[0] = data_reg[4];
                    mult_two_in_b[1] = data_reg[4];
                    mult_two_in_b[2] = data_reg[4];
                end
                5: begin
                    mult_two_in_b[0] = data_reg[5];
                    mult_two_in_b[1] = data_reg[5];
                    mult_two_in_b[2] = data_reg[5];
                end
                6: begin
                    mult_two_in_b[0] = data_reg[6];
                    mult_two_in_b[1] = data_reg[6];
                    mult_two_in_b[2] = data_reg[6];
                end
                7: begin
                    mult_two_in_b[0] = data_reg[7];
                    mult_two_in_b[1] = data_reg[7];
                    mult_two_in_b[2] = data_reg[7];
                end
                default: begin
                    mult_two_in_b[0] = 0;
                    mult_two_in_b[1] = 0;
                    mult_two_in_b[2] = 0;
                end
            endcase
        end
        default: begin
            mult_two_in_b[0] = 0;
            mult_two_in_b[1] = 0;
            mult_two_in_b[2] = 0;
        end
    endcase
    
end

//two mult output
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        for(integer i=0; i<12; i+=1) begin
            mult_two_out_reg[i] <= 0;
        end
    end
    else begin
        case(current_state) 
            TWO: begin
                case(cntr)
                    4: begin
                        mult_two_out_reg[0] <= mult_two_out[0];
                    end
                    5: begin
                        mult_two_out_reg[1] <= mult_two_out[0];
                        mult_two_out_reg[2] <= mult_two_out[1];
                    end
                    6: begin
                        mult_two_out_reg[3] <= mult_two_out[0];
                        mult_two_out_reg[4] <= mult_two_out[1];
                    end
                    7: begin
                        mult_two_out_reg[5] <= mult_two_out[0];
                    end
                    8: begin
                        mult_two_out_reg[0] <= mult_two_out[0];
                    end
                    9: begin
                        mult_two_out_reg[1] <= mult_two_out[0];
                        mult_two_out_reg[2] <= mult_two_out[1];
                    end
                    10: begin
                        mult_two_out_reg[3] <= mult_two_out[0];
                        mult_two_out_reg[4] <= mult_two_out[1];
                    end
                    11: begin
                        mult_two_out_reg[5] <= mult_two_out[0];
                    end
                    12: begin
                        mult_two_out_reg[0] <= mult_two_out[0];
                    end
                    13: begin
                        mult_two_out_reg[1] <= mult_two_out[0];
                        mult_two_out_reg[2] <= mult_two_out[1];
                    end
                    14: begin
                        mult_two_out_reg[3] <= mult_two_out[0];
                        mult_two_out_reg[4] <= mult_two_out[1];
                    end
                    15: begin
                        mult_two_out_reg[5] <= mult_two_out[0];
                    end
                    default: begin
                        for(integer i=0; i<12; i+=1) begin
                            mult_two_out_reg[i] <= mult_two_out_reg[i];
                        end
                    end
                endcase
            end
            THREE: begin
                case(cntr)
                    4: begin
                        mult_two_out_reg[0] <= mult_two_out[0];
                        mult_two_out_reg[1] <= mult_two_out[1];
                    end
                    5: begin
                        mult_two_out_reg[2] <= mult_two_out[0];
                        mult_two_out_reg[3] <= mult_two_out[1];
                        mult_two_out_reg[4] <= mult_two_out[2];
                    end
                    6: begin
                        mult_two_out_reg[5] <= mult_two_out[0];
                        mult_two_out_reg[6] <= mult_two_out[1];
                        mult_two_out_reg[7] <= mult_two_out[2];
                    end
                    7: begin
                        mult_two_out_reg[8] <= mult_two_out[0];
                        mult_two_out_reg[9] <= mult_two_out[1];
                    end
                    8: begin
                        mult_two_out_reg[0] <= mult_two_out[0];
                        mult_two_out_reg[1] <= mult_two_out[1];
                    end
                    9: begin
                        mult_two_out_reg[2] <= mult_two_out[0];
                        mult_two_out_reg[3] <= mult_two_out[1];
                        mult_two_out_reg[4] <= mult_two_out[2];
                    end
                    10: begin
                        mult_two_out_reg[5] <= mult_two_out[0];
                        mult_two_out_reg[6] <= mult_two_out[1];
                        mult_two_out_reg[7] <= mult_two_out[2];
                    end
                    11: begin
                        mult_two_out_reg[8] <= mult_two_out[0];
                        mult_two_out_reg[9] <= mult_two_out[1];
                    end
                    default: begin
                        for(integer i=0; i<12; i+=1) begin
                            mult_two_out_reg[i] <= mult_two_out_reg[i];
                        end
                    end
                endcase
            end
            FOUR: begin
                case(cntr)
                    4: begin
                        mult_two_out_reg[0] <= mult_two_out[0];
                        mult_two_out_reg[1] <= mult_two_out[1];
                        mult_two_out_reg[2] <= mult_two_out[2];
                    end
                    5: begin
                        mult_two_out_reg[3] <= mult_two_out[0];
                        mult_two_out_reg[4] <= mult_two_out[1];
                        mult_two_out_reg[5] <= mult_two_out[2];
                    end
                    6: begin
                        mult_two_out_reg[6] <= mult_two_out[0];
                        mult_two_out_reg[7] <= mult_two_out[1];
                        mult_two_out_reg[8] <= mult_two_out[2];
                    end
                    7: begin
                        mult_two_out_reg[9] <= mult_two_out[0];
                        mult_two_out_reg[10] <= mult_two_out[1];
                        mult_two_out_reg[11] <= mult_two_out[2];
                    end
                    default: begin
                        for(integer i=0; i<12; i+=1) begin
                            mult_two_out_reg[i] <= mult_two_out_reg[i];
                        end
                    end
                endcase
            end
            default: begin
                for(integer i=0; i<12; i+=1) begin
                    mult_two_out_reg[i] <= 0;
                end
            end
        endcase
    end
end

//three mult ina
always @(*) begin
    mult_three_in_a[0] = 0;
    mult_three_in_a[1] = 0;
    //mult_three_in_a[2] = 0;
    case(current_state)
        THREE: begin
            case(cntr)
                8: begin
                    mult_three_in_a[0] = data_reg[8];
                end
                9: begin
                    mult_three_in_a[0] = data_reg[9];
                    mult_three_in_a[1] = data_reg[9];
                end
                10: begin
                    mult_three_in_a[0] = data_reg[10];
                    mult_three_in_a[1] = data_reg[10];
                end
                11: begin
                    mult_three_in_a[0] = data_reg[11];
                end
                12: begin
                    mult_three_in_a[0] = data_reg[12];
                end
                13: begin
                    mult_three_in_a[0] = data_reg[13];
                    mult_three_in_a[1] = data_reg[13];
                end
                14: begin
                    mult_three_in_a[0] = data_reg[14];
                    mult_three_in_a[1] = data_reg[14];
                end
                15: begin
                    mult_three_in_a[0] = data_reg[15];
                end
                default: begin
                    mult_three_in_a[0] = 0;
                    mult_three_in_a[1] = 0;
                    //mult_three_in_a[2] = 0;
                end
            endcase
        end
        FOUR: begin
            case(cntr)
                8: begin
                    mult_three_in_a[0] = data_reg[8];
                    mult_three_in_a[1] = data_reg[8];
                    //mult_three_in_a[2] = data_reg[8];
                end
                9: begin
                    mult_three_in_a[0] = data_reg[9];
                    mult_three_in_a[1] = data_reg[9];
                    //mult_three_in_a[2] = data_reg[9];
                end
                10: begin
                    mult_three_in_a[0] = data_reg[10];
                    mult_three_in_a[1] = data_reg[10];
                    //mult_three_in_a[2] = data_reg[10];
                end
                11: begin
                    mult_three_in_a[0] = data_reg[11];
                    mult_three_in_a[1] = data_reg[11];
                    //mult_three_in_a[2] = data_reg[11];
                end
                default: begin
                    mult_three_in_a[0] = 0;
                    mult_three_in_a[1] = 0;
                    //mult_three_in_a[2] = 0;
                end
            endcase
        end
        default: begin
            mult_three_in_a[0] = 0;
            mult_three_in_a[1] = 0;
            //mult_three_in_a[2] = 0;
        end
    endcase
end

//three mult inb
always @(*) begin
    mult_three_in_b[0] = 0;
    mult_three_in_b[1] = 0;
    //mult_three_in_b[2] = 0;
    case(current_state)
        THREE: begin
            case(cntr)
                8: begin
                    mult_three_in_b[0] = sub_reg_16_25;
                end
                9: begin
                    mult_three_in_b[0] = sub_reg_06_24;
                    mult_three_in_b[1] = sub_reg_27_36;
                end
                10: begin
                    mult_three_in_b[0] = sub_reg_05_14;
                    mult_three_in_b[1] = sub_reg_17_35;
                end
                11: begin
                    mult_three_in_b[0] = sub_reg_16_25;
                end
                12: begin
                    mult_three_in_b[0] = sub_reg_510_69;
                end
                13: begin
                    mult_three_in_b[0] = sub_reg_410_68;
                    mult_three_in_b[1] = sub_reg_611_710;
                end
                14: begin
                    mult_three_in_b[0] = sub_reg_49_58;
                    mult_three_in_b[1] = sub_reg_511_79;
                end
                15: begin
                    mult_three_in_b[0] = sub_reg_510_69;
                end
                default: begin
                    mult_three_in_b[0] = 0;
                    mult_three_in_b[1] = 0;
                    //mult_three_in_b[2] = 0;
                end
            endcase
        end
        FOUR: begin
            case(cntr)
                8: begin
                    mult_three_in_b[0] = sub_reg_16_25;
                    mult_three_in_b[1] = sub_reg_27_36;
                    //mult_three_in_b[2] = sub_reg_17_35;
                end
                9: begin
                    mult_three_in_b[0] = sub_reg_06_24;
                    mult_three_in_b[1] = sub_reg_27_36;
                    //mult_three_in_b[2] = sub_reg_07_34;
                end
                10: begin
                    mult_three_in_b[0] = sub_reg_05_14;
                    mult_three_in_b[1] = sub_reg_17_35;
                    //mult_three_in_b[2] = sub_reg_07_34;
                end
                11: begin
                    mult_three_in_b[0] = sub_reg_06_24;
                    mult_three_in_b[1] = sub_reg_16_25;
                    //mult_three_in_b[2] = sub_reg_05_14;
                end
                default: begin
                    mult_three_in_b[0] = 0;
                    mult_three_in_b[1] = 0;
                    //mult_three_in_b[2] = 0;
                end
            endcase
        end
        default: begin
            mult_three_in_b[0] = 0;
            mult_three_in_b[1] = 0;
            //mult_three_in_b[2] = 0;
        end
    endcase
end

//three mult output
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        mult_three_out_reg[0] <= 0;
        mult_three_out_reg[1] <= 0;
    end
    else begin
        case(current_state)
            THREE: begin
                case(cntr)
                    8: begin
                        mult_three_out_reg[0] <= mult_three_out[0];
                    end
                    9: begin
                        mult_three_out_reg[0] <= mult_three_out[0];
                        mult_three_out_reg[1] <= mult_three_out[1];
                    end
                    10: begin
                        mult_three_out_reg[0] <= mult_three_out[0];
                        mult_three_out_reg[1] <= mult_three_out[1];
                    end
                    11: begin
                        mult_three_out_reg[1] <= mult_three_out[0];
                    end
                    12: begin
                        mult_three_out_reg[0] <= mult_three_out[0]; 
                    end
                    13: begin
                        mult_three_out_reg[0] <= mult_three_out[0]; 
                        mult_three_out_reg[1] <= mult_three_out[1];
                    end
                    14: begin
                        mult_three_out_reg[0] <= mult_three_out[0];
                        mult_three_out_reg[1] <= mult_three_out[1];
                    end
                    15: begin
                        mult_three_out_reg[1] <= mult_three_out[0];
                    end
                    default: begin
                        mult_three_out_reg[0] <= mult_three_out_reg[0];
                        mult_three_out_reg[1] <= mult_three_out_reg[1];
                    end
                endcase
            end
            FOUR: begin
                case(cntr)
                    8:  mult_three_out_reg[0] <= mult_four_out[32:0];
                    9:  mult_three_out_reg[1] <= mult_four_out[32:0];
                    10: mult_three_out_reg[0] <= mult_four_out[32:0];
                    11: begin
                        mult_three_out_reg[0] <= mult_three_out[0];
                        mult_three_out_reg[1] <= mult_four_out[32:0];
                    end
                    default: begin
                        mult_three_out_reg[0] <= mult_three_out_reg[0];
                        mult_three_out_reg[1] <= mult_three_out_reg[1];
                    end
                endcase
            end
            default: begin
                mult_three_out_reg[0] <= 0;
                mult_three_out_reg[1] <= 0;
            end
        endcase
    end
end

//four mult ina
always @(*) begin
    mult_four_in_a = 0;
    case(current_state)
        FOUR: begin
            case(cntr)
                8:  mult_four_in_a = data_reg[8];
                9:  mult_four_in_a = data_reg[9];
                10: mult_four_in_a = data_reg[10];
                11: mult_four_in_a = data_reg[11];
                12: mult_four_in_a = data_reg[12];
                13: mult_four_in_a = data_reg[13];
                14: mult_four_in_a = data_reg[14];
                15: mult_four_in_a = data_reg[15];
                default: begin
                    mult_four_in_a = 0;
                end
            endcase
        end
        default: begin
            mult_four_in_a = 0;
        end
    endcase
end

//four mult inb
always @(*) begin
    mult_four_in_b = 0;
    case(current_state)
        FOUR: begin
            case(cntr)
                8:  mult_four_in_b = {{12{sub_reg_17_35[22]}}, sub_reg_17_35};
                9:  mult_four_in_b = {{12{sub_reg_07_34[22]}}, sub_reg_07_34};
                10: mult_four_in_b = {{12{sub_reg_07_34[22]}}, sub_reg_07_34};
                11: mult_four_in_b = {{12{sub_reg_05_14[22]}}, sub_reg_05_14};
                12: mult_four_in_b = det3_reg_1;
                13: mult_four_in_b = det3_reg_2;
                14: mult_four_in_b = det3_reg_3;
                15: mult_four_in_b = det3_reg_4;
                default: begin
                    mult_four_in_b = 0;
                end
            endcase
        end
        default: begin
            mult_four_in_b = 0;
        end
    endcase
end

//four mult out
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        mult_four_out_reg <= 0;
    end
    else begin
        case(current_state)
            FOUR: begin
                case(cntr)
                    12: mult_four_out_reg <= mult_four_out;
                    13: mult_four_out_reg <= mult_four_out;
                    14: mult_four_out_reg <= mult_four_out;
                    15: mult_four_out_reg <= mult_four_out;
                    default: begin
                        mult_four_out_reg <= mult_four_out_reg;
                    end
                endcase
            end
            default: begin
                mult_four_out_reg <= 0;
            end
        endcase
    end
end

//two sub ina
always @(*) begin
    sub_two_in_a[0] = 0;
    sub_two_in_a[1] = 0;
    case(current_state)
        TWO: begin
            case(cntr)
                6:  sub_two_in_a[0] = mult_two_out_reg[1];
                7:  sub_two_in_a[0] = mult_two_out_reg[3];
                8:  sub_two_in_a[0] = mult_two_out_reg[5];
                10: sub_two_in_a[0] = mult_two_out_reg[1];
                11: sub_two_in_a[0] = mult_two_out_reg[3];
                12: sub_two_in_a[0] = mult_two_out_reg[5];
                14: sub_two_in_a[0] = mult_two_out_reg[1];
                15: sub_two_in_a[0] = mult_two_out_reg[3];
                16: sub_two_in_a[0] = mult_two_out_reg[5];
                default: begin
                    sub_two_in_a[0] = 0;
                    sub_two_in_a[1] = 0;
                end
            endcase
        end
        THREE: begin
            case(cntr)
                6: begin
                    sub_two_in_a[0] = mult_two_out_reg[2];
                end
                7: begin
                    sub_two_in_a[0] = mult_two_out_reg[5];
                    sub_two_in_a[1] = mult_two_out_reg[6];
                end
                8: begin
                    sub_two_in_a[0] = mult_two_out_reg[8];
                    sub_two_in_a[1] = mult_two_out_reg[9];
                end
                10: begin
                    sub_two_in_a[0] = mult_two_out_reg[2];
                end
                11: begin
                    sub_two_in_a[0] = mult_two_out_reg[5];
                    sub_two_in_a[1] = mult_two_out_reg[6];
                end
                12: begin
                    sub_two_in_a[0] = mult_two_out_reg[8];
                    sub_two_in_a[1] = mult_two_out_reg[9];
                end
                default: begin
                    sub_two_in_a[0] = 0;
                    sub_two_in_a[1] = 0;
                end
            endcase
        end
        FOUR: begin
            case(cntr)
                6: begin
                    sub_two_in_a[0] = mult_wire_06;
                    sub_two_in_a[1] = mult_wire_16;
                end
                7: begin
                    sub_two_in_a[0] = mult_wire_17;
                    sub_two_in_a[1] = mult_wire_27;
                end
                8: begin
                    sub_two_in_a[0] = mult_two_out_reg[3];  
                    sub_two_in_a[1] = mult_two_out_reg[9];
                end
                default: begin
                    sub_two_in_a[0] = 0;
                    sub_two_in_a[1] = 0;
                end
            endcase
        end
        default: begin
            sub_two_in_a[0] = 0;
            sub_two_in_a[1] = 0;
        end
    endcase
end

//two sub ina
always @(*) begin
    sub_two_in_b[0] = 0;
    sub_two_in_b[1] = 0;
    case(current_state)
        TWO: begin
            case(cntr)
                6:  sub_two_in_b[0] = mult_two_out_reg[0];
                7:  sub_two_in_b[0] = mult_two_out_reg[2];
                8:  sub_two_in_b[0] = mult_two_out_reg[4];
                10: sub_two_in_b[0] = mult_two_out_reg[0];
                11: sub_two_in_b[0] = mult_two_out_reg[2];
                12: sub_two_in_b[0] = mult_two_out_reg[4];
                14: sub_two_in_b[0] = mult_two_out_reg[0];
                15: sub_two_in_b[0] = mult_two_out_reg[2];
                16: sub_two_in_b[0] = mult_two_out_reg[4];
                default: begin
                    sub_two_in_b[0] = 0;
                    sub_two_in_b[1] = 0;
                end
            endcase
        end
        THREE: begin
            case(cntr)
                6: begin
                    sub_two_in_b[0] = mult_two_out_reg[0];
                end
                7: begin
                    sub_two_in_b[0] = mult_two_out_reg[1];
                    sub_two_in_b[1] = mult_two_out_reg[3];
                end
                8: begin
                    sub_two_in_b[0] = mult_two_out_reg[4];
                    sub_two_in_b[1] = mult_two_out_reg[7];
                end
                10: begin
                    sub_two_in_b[0] = mult_two_out_reg[0];
                end
                11: begin
                    sub_two_in_b[0] = mult_two_out_reg[1];
                    sub_two_in_b[1] = mult_two_out_reg[3];
                end
                12: begin
                    sub_two_in_b[0] = mult_two_out_reg[4];
                    sub_two_in_b[1] = mult_two_out_reg[7];
                end
                default: begin
                    sub_two_in_b[0] = 0;
                    sub_two_in_b[1] = 0;
                end
            endcase
        end
        FOUR: begin
            case(cntr)
                6: begin
                    sub_two_in_b[0] = mult_two_out_reg[1];
                    sub_two_in_b[1] = mult_two_out_reg[4];
                end
                7: begin
                    sub_two_in_b[0] = mult_two_out_reg[5];
                    sub_two_in_b[1] = mult_two_out_reg[8];
                end
                8: begin
                    sub_two_in_b[0] = mult_two_out_reg[0];  
                    sub_two_in_b[1] = mult_two_out_reg[2];
                end
                default: begin
                    sub_two_in_b[0] = 0;
                    sub_two_in_b[1] = 0;
                end
            endcase
        end
        default: begin
            sub_two_in_b[0] = 0;
            sub_two_in_b[1] = 0;
        end
    endcase
end

//two sub out
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        sub_reg_05_14     <= 0;
        sub_reg_16_25     <= 0;
        sub_reg_27_36     <= 0;
        sub_reg_49_58     <= 0;
        sub_reg_510_69    <= 0;
        sub_reg_611_710   <= 0;
        sub_reg_813_912   <= 0;
        sub_reg_914_1013  <= 0;
        sub_reg_1015_1114 <= 0;

        sub_reg_06_24     <= 0;
        sub_reg_17_35     <= 0;
        sub_reg_410_68    <= 0;
        sub_reg_511_79    <= 0;
        
        sub_reg_07_34     <= 0;  
    end
    else begin
        case(current_state)
            TWO: begin
                case(cntr)
                    6: sub_reg_05_14      <= sub_two_out[0];
                    7: sub_reg_16_25      <= sub_two_out[0];
                    8: sub_reg_27_36      <= sub_two_out[0];
                    10: sub_reg_49_58     <= sub_two_out[0];
                    11: sub_reg_510_69    <= sub_two_out[0];
                    12: sub_reg_611_710   <= sub_two_out[0];
                    14: sub_reg_813_912   <= sub_two_out[0];
                    15: sub_reg_914_1013  <= sub_two_out[0];
                    16: sub_reg_1015_1114 <= sub_two_out[0];
                    default: begin
                        sub_reg_05_14     <= sub_reg_05_14;
                        sub_reg_16_25     <= sub_reg_16_25;
                        sub_reg_27_36     <= sub_reg_27_36;
                        sub_reg_49_58     <= sub_reg_49_58;
                        sub_reg_510_69    <= sub_reg_510_69;
                        sub_reg_611_710   <= sub_reg_611_710;
                        sub_reg_813_912   <= sub_reg_813_912;
                        sub_reg_914_1013  <= sub_reg_914_1013;
                        sub_reg_1015_1114 <= sub_reg_1015_1114;

                        sub_reg_06_24     <= sub_reg_06_24;
                        sub_reg_17_35     <= sub_reg_17_35;
                        sub_reg_410_68    <= sub_reg_410_68;
                        sub_reg_511_79    <= sub_reg_511_79;
                        sub_reg_07_34     <= sub_reg_07_34;  
                    end
                endcase
            end
            THREE: begin
                case(cntr)
                    6: begin
                        sub_reg_05_14 <= sub_two_out[0];
                    end
                    7: begin
                        sub_reg_06_24 <= sub_two_out[0];
                        sub_reg_16_25 <= sub_two_out[1];
                    end
                    8: begin
                        sub_reg_17_35 <= sub_two_out[0];
                        sub_reg_27_36 <= sub_two_out[1];
                    end
                    10: begin
                        sub_reg_49_58 <= sub_two_out[0];
                    end
                    11: begin
                        sub_reg_410_68 <= sub_two_out[0];
                        sub_reg_510_69 <= sub_two_out[1];
                    end
                    12: begin
                        sub_reg_511_79 <= sub_two_out[0];
                        sub_reg_611_710 <= sub_two_out[1];
                    end
                    default: begin
                        sub_reg_05_14     <= sub_reg_05_14;
                        sub_reg_16_25     <= sub_reg_16_25;
                        sub_reg_27_36     <= sub_reg_27_36;
                        sub_reg_49_58     <= sub_reg_49_58;
                        sub_reg_510_69    <= sub_reg_510_69;
                        sub_reg_611_710   <= sub_reg_611_710;
                        sub_reg_813_912   <= sub_reg_813_912;
                        sub_reg_914_1013  <= sub_reg_914_1013;
                        sub_reg_1015_1114 <= sub_reg_1015_1114;

                        sub_reg_06_24     <= sub_reg_06_24;
                        sub_reg_17_35     <= sub_reg_17_35;
                        sub_reg_410_68    <= sub_reg_410_68;
                        sub_reg_511_79    <= sub_reg_511_79;

                        sub_reg_07_34     <= sub_reg_07_34;  
                    end
                endcase
            end
            FOUR: begin
                case(cntr)
                    6: begin
                        sub_reg_06_24 <= sub_two_out[0];
                        sub_reg_16_25 <= sub_two_out[1];
                    end
                    7: begin
                        sub_reg_17_35 <= sub_two_out[0];
                        sub_reg_27_36 <= sub_two_out[1];
                    end
                    8: begin
                        sub_reg_05_14 <= sub_two_out[0];  
                        sub_reg_07_34 <= sub_two_out[1];
                    end
                    default: begin
                        sub_reg_05_14     <= sub_reg_05_14;
                        sub_reg_16_25     <= sub_reg_16_25;
                        sub_reg_27_36     <= sub_reg_27_36;
                        sub_reg_49_58     <= sub_reg_49_58;
                        sub_reg_510_69    <= sub_reg_510_69;
                        sub_reg_611_710   <= sub_reg_611_710;
                        sub_reg_813_912   <= sub_reg_813_912;
                        sub_reg_914_1013  <= sub_reg_914_1013;
                        sub_reg_1015_1114 <= sub_reg_1015_1114;

                        sub_reg_06_24     <= sub_reg_06_24;
                        sub_reg_17_35     <= sub_reg_17_35;
                        sub_reg_410_68    <= sub_reg_410_68;
                        sub_reg_511_79    <= sub_reg_511_79;

                        sub_reg_07_34     <= sub_reg_07_34;  
                    end
                endcase
            end
            default: begin
                sub_reg_05_14     <= 0;
                sub_reg_16_25     <= 0;
                sub_reg_27_36     <= 0;
                sub_reg_49_58     <= 0;
                sub_reg_510_69    <= 0;
                sub_reg_611_710   <= 0;
                sub_reg_813_912   <= 0;
                sub_reg_914_1013  <= 0;
                sub_reg_1015_1114 <= 0;

                sub_reg_06_24     <= 0;
                sub_reg_17_35     <= 0;
                sub_reg_410_68    <= 0;
                sub_reg_511_79    <= 0;

                sub_reg_07_34     <= 0;
            end
        endcase
    end
end

//three sub ina
always @(*) begin
    sub_three_in_a[0] = 0; 
    sub_three_in_a[1] = 0; 
    case(current_state)
        THREE: begin
            case(cntr)
                10: sub_three_in_a[0] = det3_reg_1;
                11: sub_three_in_a[0] = det3_reg_2;
                14: sub_three_in_a[0] = det3_reg_3;
                15: sub_three_in_a[0] = det3_reg_4;
                default: begin
                    sub_three_in_a[0] = 0;
                    sub_three_in_a[1] = 0;
                end
            endcase
        end
        FOUR: begin
            case(cntr)
                9: begin
                    sub_three_in_a[0] = det3_reg_4;
                end
                10: begin
                    sub_three_in_a[0] = det3_reg_1;
                    sub_three_in_a[1] = det3_reg_3;
                end
                11: begin
                    sub_three_in_a[0] = det3_reg_2;
                end
                default: begin
                    sub_three_in_a[0] = 0;
                    sub_three_in_a[1] = 0;
                end
            endcase
        end
    endcase
end

//three sub inb
always @(*) begin
    sub_three_in_b[0] = 0; 
    sub_three_in_b[1] = 0; 
    case(current_state)
        THREE: begin
            case(cntr)
                10: sub_three_in_b[0] = mult_three_out_reg[0];
                11: sub_three_in_b[0] = mult_three_out_reg[1];
                14: sub_three_in_b[0] = mult_three_out_reg[0];
                15: sub_three_in_b[0] = mult_three_out_reg[1];
                default: begin
                    sub_three_in_b[0] = 0;
                    sub_three_in_b[1] = 0;
                end
            endcase
        end
        FOUR: begin
            case(cntr)
                9: begin
                    sub_three_in_b[0] = mult_three_out[0];
                end
                10: begin
                    sub_three_in_b[0] = mult_three_out[1];
                    sub_three_in_b[1] = mult_three_out_reg[1];
                end
                11: begin
                    sub_three_in_b[0] = mult_three_out_reg[0];
                end
                default: begin
                    sub_three_in_b[0] = 0;
                    sub_three_in_b[1] = 0;
                end
            endcase
        end
        default: begin
            sub_three_in_b[0] = 0;
            sub_three_in_b[1] = 0;
        end
    endcase
end

//three sum ina
always @(*) begin
    sum_three_in_a[0] = 0; 
    sum_three_in_a[1] = 0; 
    case(current_state)
        THREE: begin
            case(cntr)
                11: sum_three_in_a[0] = det3_reg_1;
                12: sum_three_in_a[0] = det3_reg_2;
                15: sum_three_in_a[0] = det3_reg_3;
                16: sum_three_in_a[0] = det3_reg_4;
                default: begin
                    sum_three_in_a[0] = 0;
                    sum_three_in_a[1] = 0;
                end
            endcase
        end
        FOUR: begin
            case(cntr)
                10: begin
                    sum_three_in_a[0] = det3_reg_4;
                end
                11: begin
                    sum_three_in_a[0] = det3_reg_1;
                end
                12: begin
                    sum_three_in_a[0] = det3_reg_2;
                    sum_three_in_a[1] = det3_reg_3;
                end
                default: begin
                    sum_three_in_a[0] = 0;
                    sum_three_in_a[1] = 0;
                end
            endcase
        end
        default: begin
            sum_three_in_a[0] = 0;
            sum_three_in_a[1] = 0;
        end
    endcase
end

//sum three inb
always @(*) begin
    sum_three_in_b[0] = 0; 
    sum_three_in_b[1] = 0; 
    case(current_state)
        THREE: begin
            case(cntr)
                11: sum_three_in_b[0] = mult_three_out_reg[0];
                12: sum_three_in_b[0] = mult_three_out_reg[1];
                15: sum_three_in_b[0] = mult_three_out_reg[0];
                16: sum_three_in_b[0] = mult_three_out_reg[1];
                default: begin
                    sum_three_in_b[0] = 0;
                    sum_three_in_b[1] = 0;
                end
            endcase
        end
        FOUR: begin
            case(cntr)
                10: begin
                    sum_three_in_b[0] = mult_three_out[0];
                end
                11: begin
                    sum_three_in_b[0] = mult_three_out[1];
                end
                12: begin
                    sum_three_in_b[0] = mult_three_out_reg[0];
                    sum_three_in_b[1] = mult_three_out_reg[1];
                end
                default: begin
                    sum_three_in_b[0] = 0;
                    sum_three_in_b[1] = 0;
                end
            endcase
        end
        default: begin
            sum_three_in_b[0] = 0;
            sum_three_in_b[1] = 0;
        end
    endcase
end


Two_mult Twm0(.in_a(mult_two_in_a[0]), .in_b(mult_two_in_b[0]), .out(mult_two_out[0]));
Two_mult Twm1(.in_a(mult_two_in_a[1]), .in_b(mult_two_in_b[1]), .out(mult_two_out[1]));
Two_mult Twm2(.in_a(mult_two_in_a[2]), .in_b(mult_two_in_b[2]), .out(mult_two_out[2]));

Three_mult Thm0(.in_a(mult_three_in_a[0]), .in_b(mult_three_in_b[0]), .out(mult_three_out[0]));
Three_mult Thm1(.in_a(mult_three_in_a[1]), .in_b(mult_three_in_b[1]), .out(mult_three_out[1]));
//Three_mult Thm2(.in_a(mult_three_in_a[2]), .in_b(mult_three_in_b[2]), .out(mult_three_out[2]));

Four_mult Fm0(.in_a(mult_four_in_a), .in_b(mult_four_in_b), .out(mult_four_out));

Two_sub Tws0(.in_a(sub_two_in_a[0]), .in_b(sub_two_in_b[0]), .out(sub_two_out[0]));
Two_sub Tws1(.in_a(sub_two_in_a[1]), .in_b(sub_two_in_b[1]), .out(sub_two_out[1]));

Three_sub Thsb0(.in_a(sub_three_in_a[0]), .in_b(sub_three_in_b[0]), .out(sub_three_out[0]));
Three_sub Thsb1(.in_a(sub_three_in_a[1]), .in_b(sub_three_in_b[1]), .out(sub_three_out[1]));
Three_sum Thsm0(.in_a(sum_three_in_a[0]), .in_b(sum_three_in_b[0]), .out(sum_three_out[0]));
Three_sum Thsm1(.in_a(sum_three_in_a[1]), .in_b(sum_three_in_b[1]), .out(sum_three_out[1]));
//===============================================================
//                       Output
//===============================================================
//for outvalid
always @(*) begin
    out_valid = 0; 
    case(current_state)
        TWO: begin
            if(cntr == 16)
                out_valid = 1;
            else
                out_valid = 0;
        end
        THREE: begin
            if(cntr == 16)
                out_valid = 1;
            else
                out_valid = 0;
        end
        FOUR: begin
            if(cntr == 16)
                out_valid = 1;
            else
                out_valid = 0;
        end
        default: out_valid = 0;
    endcase
    
end

//for stealing clock(wire the result to out)
always @(*) begin
    // Assign default values to prevent latches
    sub_wire_1015_1114 = 0;
    det3_wire_4 = 0;
    det4_wire = 0;
    mult_wire_9_2367 = 0;
    mult_wire_10_1357 = 0;
    mult_wire_11_1256 = 0;
    mult_wire_06 = 0;
    mult_wire_16 = 0;
    mult_wire_17 = 0;
    mult_wire_27 = 0;

    if(!rst_n) begin
        // Reset condition
        sub_wire_1015_1114 = 0;
        det3_wire_4 = 0;
        det4_wire = 0;
        mult_wire_9_2367 = 0;
        mult_wire_10_1357 = 0;
        mult_wire_11_1256 = 0;
        mult_wire_06 = 0;
        mult_wire_16 = 0;
        mult_wire_17 = 0;
        mult_wire_27 = 0;
    end
    else begin
        case(current_state)
            TWO: begin
                if(cntr == 16)
                    sub_wire_1015_1114 = mult_two_out_reg[5] - mult_two_out_reg[4];
                else
                    sub_wire_1015_1114 = 0;
            end
            THREE: begin
                if(cntr == 16)
                    det3_wire_4 = det3_reg_4 + mult_three_out_reg[1];
                else
                    det3_wire_4 = 0;
            end
            FOUR: begin
                case(cntr)
                    6: begin
                        mult_wire_06 = mult_two_out[0];
                        mult_wire_16 = mult_two_out[1];
                    end
                    7: begin
                        mult_wire_17 = mult_two_out[1];
                        mult_wire_27 = mult_two_out[2];
                    end
                    9: mult_wire_9_2367 = mult_three_out[1];
                    10: mult_wire_10_1357 = mult_three_out[1];
                    11: mult_wire_11_1256 = mult_three_out[1];
                    16: det4_wire = det4_reg + mult_four_out_reg;
                endcase
            end
        endcase
    end
end

//for out data
always @(*) begin
    out_data = 207'd0; 
    case(current_state)
        TWO: begin
            if(cntr == 16) begin
                out_data = {sub_reg_05_14, sub_reg_16_25, sub_reg_27_36, sub_reg_49_58, sub_reg_510_69, sub_reg_611_710, sub_reg_813_912, sub_reg_914_1013, sub_wire_1015_1114};
            end
            else
                out_data = 207'd0;
        end
        THREE: begin
            if(cntr == 16) begin
                out_data = {3'b000, {16{det3_reg_1[34]}}, det3_reg_1, {16{det3_reg_2[34]}}, det3_reg_2, {16{det3_reg_3[34]}}, det3_reg_3, {16{det3_wire_4[34]}}, det3_wire_4};
            end
            else
                out_data = 207'd0;
        end
        FOUR: begin
            if(cntr == 16) begin
                out_data = {{160{det4_wire[46]}}, det4_wire};
            end
            else
                out_data = 207'd0;
        end
        default: out_data = 207'd0;
    endcase
    
end

endmodule

module Two_mult(
    input  signed [10:0] in_a,
    input  signed [10:0] in_b,
    output signed [21:0] out
);
assign out = in_a * in_b;
endmodule

module Three_mult(
    input signed  [10:0] in_a,
    input signed  [22:0] in_b,
    output signed [32:0] out
);
assign out = in_a * in_b;
endmodule

module Four_mult(
    input signed  [10:0] in_a,
    input signed  [34:0] in_b,
    output signed [44:0] out
);
assign out = in_a * in_b;
endmodule

module Two_sub(
    input signed  [21:0] in_a,
    input signed  [21:0] in_b,
    output signed [22:0] out
);
assign out = in_a - in_b;
endmodule

module Three_sub(
    input signed  [32:0] in_a,
    input signed  [34:0] in_b,
    output signed [34:0] out
);
assign out = in_a - in_b;
endmodule

module Three_sum(
    input signed  [32:0] in_a,
    input signed  [34:0] in_b,
    output signed [34:0] out
);
assign out = in_a + in_b;
endmodule