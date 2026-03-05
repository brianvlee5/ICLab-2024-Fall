/**************************************************************************/
// Copyright (c) 2024, OASIS Lab
// MODULE: SA
// FILE NAME: SA.v
// VERSRION: 1.0
// DATE: Nov 06, 2024
// AUTHOR: Yen-Ning Tung, NYCU AIG
// CODE TYPE: RTL or Behavioral Level (Verilog)
// DESCRIPTION: 2024 Fall IC Lab / Exersise Lab08 / SA
// MODIFICATION HISTORY:
// Date                 Description
// 
/**************************************************************************/

// synopsys translate_off
`ifdef RTL
	`include "GATED_OR.v"
`else
	`include "Netlist/GATED_OR_SYN.v"
`endif
// synopsys translate_on


module SA(
    //Input signals
    clk,
    rst_n,
    cg_en,
    in_valid,
    T,
    in_data,
    w_Q,
    w_K,
    w_V,

    //Output signals
    out_valid,
    out_data
    );

input clk;
input rst_n;
input in_valid;
input cg_en;
input [3:0] T;
input signed [7:0] in_data;
input signed [7:0] w_Q;
input signed [7:0] w_K;
input signed [7:0] w_V;

output reg out_valid;
output reg signed [63:0] out_data;

//==============================================//
//       parameter & integer declaration        //
//==============================================//
parameter IDLE = 3'd0;
parameter READ_Q = 3'd1;
parameter READ_K = 3'd2;
parameter READ_V = 3'd3;
parameter OUTPUT = 3'd4;

integer i, j;



//==============================================//
//           reg & wire declaration             //
//==============================================//
reg [2:0] current_state, next_state;
reg [3:0] t_reg;
reg [2:0] row_cntr, col_cntr;
reg [2:0] row_cntr_delay, col_cntr_delay;

reg signed [7:0] in_data_reg [0:7][0:7];
reg signed [18:0] q_reg [0:7][0:7];
reg signed [18:0] k_reg [0:7][0:7];
reg signed [18:0] v_reg [0:7][0:7];//also used for w_q
reg signed [38:0] a_reg [0:7][0:7];

reg signed [38:0] mult_39x19_ina [0:7];
reg signed [18:0] mult_39x19_inb [0:7];
reg signed [56:0] mult_39x19_out [0:7];

reg signed [7:0] mult_8x8_ina [0:7];
reg signed [7:0] mult_8x8_inb [0:7];
reg signed [15:0] mult_8x8_out [0:7];

reg signed [56:0] mat_mult_res [0:7];
reg signed [38:0] rns_in;
reg signed [38:0] rns_out;
reg signed [63:0] sum_mult_res;

reg signed [63:0] out_data_reg;
reg out_valid_reg;

reg out_ctrl;
reg t_ctrl;
reg k_ctrl;

reg out_clk;
reg t_clk;
reg k_clk;

reg a_ctrl [0:7];
reg a_clk [0:7];

reg q_ctrl [0:7];
reg q_clk [0:7];

//===============================================================
//                       state
//===============================================================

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
				next_state = READ_Q;
			else
				next_state = IDLE;
		end
		READ_Q: begin
			if(col_cntr == 7 && row_cntr == 7)
				next_state = READ_K;
			else
				next_state = READ_Q;
		end
		READ_K: begin
			if(col_cntr == 7 && row_cntr == 7)
				next_state = READ_V;
			else
				next_state = READ_K;
		end
		READ_V: begin
			if(col_cntr == 7 && row_cntr == 7)
				next_state = OUTPUT;
			else
				next_state = READ_V;
		end
		OUTPUT: begin
			if(col_cntr == 7 && row_cntr == t_reg-1)
				next_state = IDLE;
			else
				next_state = OUTPUT;
		end
		default: next_state = 3'dx;
	endcase
end

//col cntr
always @(posedge clk or negedge rst_n) begin
	if(!rst_n)	
		col_cntr <= 0;
	else begin
		if(current_state == IDLE) begin
			if(in_valid)
				col_cntr <= 1;
			else
				col_cntr <= 0;
		end
		else begin
			if(col_cntr > 6)
				col_cntr <= 0;
			else
				col_cntr <= col_cntr + 1;
		end
	end
end

//row cntr
always @(posedge clk or negedge rst_n) begin
	if(!rst_n)	
		row_cntr <= 0;
	else begin
		if(current_state == IDLE)
			row_cntr <= 0;
		else begin
			if(col_cntr == 7) begin
				if(row_cntr > 6)
					row_cntr <= 0;
				else
					row_cntr <= row_cntr + 1;
			end
			else
				row_cntr <= row_cntr;
		end
	end
end

always @(posedge clk or negedge rst_n) begin
	if(!rst_n) begin
		col_cntr_delay <= 0;
		row_cntr_delay <= 0;
	end
	else begin
		col_cntr_delay <= col_cntr;
		row_cntr_delay <= row_cntr;
	end
end

//===============================================================
//                      storage 
//===============================================================
always @(posedge t_clk or negedge rst_n) begin
	if(!rst_n)	
		t_reg <= 0;
	else begin
		if(current_state == IDLE && in_valid)
			t_reg <= T;
		else
			t_reg <= t_reg;
	end
end

//in data
always @(posedge clk or negedge rst_n) begin
	if(!rst_n) begin
		for(i=0; i<8; i+=1) begin
			for(j=0; j<8; j+=1) begin
				in_data_reg[i][j] <= 0;
			end
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				if(in_valid)
					in_data_reg[0][0] <= in_data;
				else
					in_data_reg[0][0] <= 0;
			end
			READ_Q: begin
				in_data_reg[row_cntr][col_cntr] <= in_data;
			end
			default: begin
				for(i=0; i<8; i+=1) begin
					for(j=0; j<8; j+=1) begin
						in_data_reg[i][j] <= in_data_reg[i][j];
					end
				end
			end
		endcase
	end
end

//w_q and V
always @(posedge clk or negedge rst_n) begin
	if(!rst_n) begin
		for(i=0; i<8; i+=1) begin
			for(j=0; j<8; j+=1) begin
				v_reg[i][j] <= 0;
			end
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				if(in_valid)
					v_reg[0][0] <= w_Q;
				else
					v_reg[0][0] <= 0;
			end
			READ_Q: begin
				v_reg[row_cntr][col_cntr] <= w_Q;
			end
			READ_K: begin
				if(row_cntr == 7 && col_cntr == 7) begin
					for(i=0; i<8; i+=1) begin
						for(j=0; j<8; j+=1) begin
							v_reg[i][j] <= 0;
						end
					end
				end
				else begin
					for(i=0; i<8; i+=1) begin
						for(j=0; j<8; j+=1) begin
							v_reg[i][j] <= v_reg[i][j];
						end
					end
				end
			end
			READ_V: begin
				for(i=0; i<8; i+=1) v_reg[i][col_cntr] <= v_reg[i][col_cntr] + mult_8x8_out[i];
			end
			default: begin
				for(i=0; i<8; i+=1) begin
					for(j=0; j<8; j+=1) begin
						v_reg[i][j] <= v_reg[i][j];
					end
				end
			end
		endcase
	end
end

//a reg
/*
always @(posedge clk or negedge rst_n) begin
	if(!rst_n) begin	
		for(i=0; i<8; i+=1) begin
			for(j=0; j<8; j+=1) begin
				a_reg[i][j] <= 0;
			end
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(i=0; i<8; i+=1) begin
					for(j=0; j<8; j+=1) begin
						a_reg[i][j] <= 0;
					end
				end
			end
			READ_V: begin
				a_reg[row_cntr][col_cntr] <= sum_mult_res;
				//for scale and RELU
				a_reg[row_cntr_delay][col_cntr_delay] <= rns_out;
			end
			OUTPUT: begin
				if(row_cntr_delay == 7 && col_cntr_delay == 7)
					a_reg[row_cntr_delay][col_cntr_delay] <= rns_out;
				else
					a_reg[row_cntr_delay][col_cntr_delay] <= a_reg[row_cntr_delay][col_cntr_delay];
			end
			default: begin
				for(i=0; i<8; i+=1) begin
					for(j=0; j<8; j+=1) begin
						a_reg[i][j] <= a_reg[i][j];
					end
				end
			end
		endcase
	end
end
*/

always @(posedge a_clk[0] or negedge rst_n) begin
	if(!rst_n) begin	
		for(j=0; j<8; j+=1) begin
			a_reg[0][j] <= 0;
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(j=0; j<8; j+=1) begin
					a_reg[0][j] <= 0;
				end
			end
			READ_V: begin
				if(row_cntr == 0)
					a_reg[0][col_cntr] <= sum_mult_res;
				else
					a_reg[0][col_cntr] <= a_reg[0][col_cntr];
				//for scale and RELU
				if(row_cntr_delay == 0)
					a_reg[0][col_cntr_delay] <= rns_out;
				else
					a_reg[0][col_cntr_delay] <= a_reg[0][col_cntr_delay];
			end
			default: begin
				for(j=0; j<8; j+=1) begin
					a_reg[0][j] <= a_reg[0][j];
				end
			end
		endcase
	end
end

always @(posedge a_clk[1] or negedge rst_n) begin
	if(!rst_n) begin	
		for(j=0; j<8; j+=1) begin
			a_reg[1][j] <= 0;
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(j=0; j<8; j+=1) begin
					a_reg[1][j] <= 0;
				end
			end
			READ_V: begin
				if(row_cntr == 1)
					a_reg[1][col_cntr] <= sum_mult_res;
				else
					a_reg[1][col_cntr] <= a_reg[1][col_cntr];
				//for scale and RELU
				if(row_cntr_delay == 1)
					a_reg[1][col_cntr_delay] <= rns_out;
				else
					a_reg[1][col_cntr_delay] <= a_reg[1][col_cntr_delay];
			end
			default: begin
				for(j=0; j<8; j+=1) begin
					a_reg[1][j] <= a_reg[1][j];
				end
			end
		endcase
	end
end

always @(posedge a_clk[2] or negedge rst_n) begin
	if(!rst_n) begin	
		for(j=0; j<8; j+=1) begin
			a_reg[2][j] <= 0;
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(j=0; j<8; j+=1) begin
					a_reg[2][j] <= 0;
				end
			end
			READ_V: begin
				if(row_cntr == 2)
					a_reg[2][col_cntr] <= sum_mult_res;
				else
					a_reg[2][col_cntr] <= a_reg[2][col_cntr];
				//for scale and RELU
				if(row_cntr_delay == 2)
					a_reg[2][col_cntr_delay] <= rns_out;
				else
					a_reg[2][col_cntr_delay] <= a_reg[2][col_cntr_delay];
			end
			default: begin
				for(j=0; j<8; j+=1) begin
					a_reg[2][j] <= a_reg[2][j];
				end
			end
		endcase
	end
end

always @(posedge a_clk[3] or negedge rst_n) begin
	if(!rst_n) begin	
		for(j=0; j<8; j+=1) begin
			a_reg[3][j] <= 0;
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(j=0; j<8; j+=1) begin
					a_reg[3][j] <= 0;
				end
			end
			READ_V: begin
				if(row_cntr == 3)
					a_reg[3][col_cntr] <= sum_mult_res;
				else
					a_reg[3][col_cntr] <= a_reg[3][col_cntr];
				//for scale and RELU
				if(row_cntr_delay == 3)
					a_reg[3][col_cntr_delay] <= rns_out;
				else
					a_reg[3][col_cntr_delay] <= a_reg[3][col_cntr_delay];
			end
			default: begin
				for(j=0; j<8; j+=1) begin
					a_reg[3][j] <= a_reg[3][j];
				end
			end
		endcase
	end
end

always @(posedge a_clk[4] or negedge rst_n) begin
	if(!rst_n) begin	
		for(j=0; j<8; j+=1) begin
			a_reg[4][j] <= 0;
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(j=0; j<8; j+=1) begin
					a_reg[4][j] <= 0;
				end
			end
			READ_V: begin
				if(row_cntr == 4)
					a_reg[4][col_cntr] <= sum_mult_res;
				else
					a_reg[4][col_cntr] <= a_reg[4][col_cntr];
				//for scale and RELU
				if(row_cntr_delay == 4)
					a_reg[4][col_cntr_delay] <= rns_out;
				else
					a_reg[4][col_cntr_delay] <= a_reg[4][col_cntr_delay];
			end
			default: begin
				for(j=0; j<8; j+=1) begin
					a_reg[4][j] <= a_reg[4][j];
				end
			end
		endcase
	end
end

always @(posedge a_clk[5] or negedge rst_n) begin
	if(!rst_n) begin	
		for(j=0; j<8; j+=1) begin
			a_reg[5][j] <= 0;
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(j=0; j<8; j+=1) begin
					a_reg[5][j] <= 0;
				end
			end
			READ_V: begin
				if(row_cntr == 5)
					a_reg[5][col_cntr] <= sum_mult_res;
				else
					a_reg[5][col_cntr] <= a_reg[5][col_cntr];
				//for scale and RELU
				if(row_cntr_delay == 5)
					a_reg[5][col_cntr_delay] <= rns_out;
				else
					a_reg[5][col_cntr_delay] <= a_reg[5][col_cntr_delay];
			end
			default: begin
				for(j=0; j<8; j+=1) begin
					a_reg[5][j] <= a_reg[5][j];
				end
			end
		endcase
	end
end

always @(posedge a_clk[6] or negedge rst_n) begin
	if(!rst_n) begin	
		for(j=0; j<8; j+=1) begin
			a_reg[6][j] <= 0;
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(j=0; j<8; j+=1) begin
					a_reg[6][j] <= 0;
				end
			end
			READ_V: begin
				if(row_cntr == 6)
					a_reg[6][col_cntr] <= sum_mult_res;
				else
					a_reg[6][col_cntr] <= a_reg[6][col_cntr];
				//for scale and RELU
				if(row_cntr_delay == 6)
					a_reg[6][col_cntr_delay] <= rns_out;
				else
					a_reg[6][col_cntr_delay] <= a_reg[6][col_cntr_delay];
			end
			default: begin
				for(j=0; j<8; j+=1) begin
					a_reg[6][j] <= a_reg[6][j];
				end
			end
		endcase
	end
end

always @(posedge a_clk[7] or negedge rst_n) begin
	if(!rst_n) begin	
		for(j=0; j<8; j+=1) begin
			a_reg[7][j] <= 0;
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(j=0; j<8; j+=1) begin
					a_reg[7][j] <= 0;
				end
			end
			READ_V: begin
				if(row_cntr == 7)
					a_reg[7][col_cntr] <= sum_mult_res;
				else
					a_reg[7][col_cntr] <= a_reg[7][col_cntr];
				//for scale and RELU
				if(row_cntr_delay == 7)
					a_reg[7][col_cntr_delay] <= rns_out;
				else
					a_reg[7][col_cntr_delay] <= a_reg[7][col_cntr_delay];
			end
			OUTPUT: begin
				if(row_cntr_delay == 7 && col_cntr_delay == 7)
					a_reg[7][col_cntr_delay] <= rns_out;
				else
					a_reg[7][col_cntr_delay] <= a_reg[7][col_cntr_delay];
			end
			default: begin
				for(j=0; j<8; j+=1) begin
					a_reg[7][j] <= a_reg[7][j];
				end
			end
		endcase
	end
end



//k reg
always @(posedge clk or negedge rst_n) begin
	if(!rst_n)begin
		for(i=0; i<8; i+=1) begin
			for(j=0; j<8; j+=1) begin
				k_reg[i][j] <= 0;
			end
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(i=0; i<8; i+=1) begin
					for(j=0; j<8; j+=1) begin
						k_reg[i][j] <= 0;
					end
				end
			end
			READ_K: begin
				for(i=0; i<8; i+=1) k_reg[i][col_cntr] <= k_reg[i][col_cntr] + mult_8x8_out[i];
			end
			default: begin
				for(i=0; i<8; i+=1) begin
					for(j=0; j<8; j+=1) begin
						k_reg[i][j] <= k_reg[i][j];
					end
				end
			end
		endcase
	end
end

//q reg
/*
always @(posedge clk or negedge rst_n) begin
	if(!rst_n) begin	
		for(i=0; i<8; i+=1) begin
			for(j=0; j<8; j+=1) begin
				q_reg[i][j] <= 0;
			end
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(i=0; i<8; i+=1) begin
					for(j=0; j<8; j+=1) begin
						q_reg[i][j] <= 0;
					end
				end
			end
			READ_K: begin
				q_reg[row_cntr][col_cntr] <= sum_mult_res;
			end
			default: begin
				for(i=0; i<8; i+=1) begin
					for(j=0; j<8; j+=1) begin
						q_reg[i][j] <= q_reg[i][j];
					end
				end
			end
		endcase
	end
end
*/

always @(posedge q_clk[0] or negedge rst_n) begin
	if(!rst_n) begin	
		for(j=0; j<8; j+=1) begin
			q_reg[0][j] <= 0;
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(j=0; j<8; j+=1) begin
					q_reg[0][j] <= 0;
				end
			end
			READ_K: begin
				if(row_cntr == 0)
					q_reg[0][col_cntr] <= sum_mult_res;
				else
					q_reg[0][col_cntr] <= q_reg[0][col_cntr];
			end
			default: begin
				for(j=0; j<8; j+=1) begin
					q_reg[0][j] <= q_reg[0][j];
				end
			end
		endcase
	end
end

always @(posedge q_clk[1] or negedge rst_n) begin
	if(!rst_n) begin	
		for(j=0; j<8; j+=1) begin
			q_reg[1][j] <= 0;
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(j=0; j<8; j+=1) begin
					q_reg[1][j] <= 0;
				end
			end
			READ_K: begin
				if(row_cntr == 1)
					q_reg[1][col_cntr] <= sum_mult_res;
				else
					q_reg[1][col_cntr] <= q_reg[1][col_cntr];
			end
			default: begin
				for(j=0; j<8; j+=1) begin
					q_reg[1][j] <= q_reg[1][j];
				end
			end
		endcase
	end
end

always @(posedge q_clk[2] or negedge rst_n) begin
	if(!rst_n) begin	
		for(j=0; j<8; j+=1) begin
			q_reg[2][j] <= 0;
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(j=0; j<8; j+=1) begin
					q_reg[2][j] <= 0;
				end
			end
			READ_K: begin
				if(row_cntr == 2)
					q_reg[2][col_cntr] <= sum_mult_res;
				else
					q_reg[2][col_cntr] <= q_reg[2][col_cntr];
			end
			default: begin
				for(j=0; j<8; j+=1) begin
					q_reg[2][j] <= q_reg[2][j];
				end
			end
		endcase
	end
end

always @(posedge q_clk[3] or negedge rst_n) begin
	if(!rst_n) begin	
		for(j=0; j<8; j+=1) begin
			q_reg[3][j] <= 0;
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(j=0; j<8; j+=1) begin
					q_reg[3][j] <= 0;
				end
			end
			READ_K: begin
				if(row_cntr == 3)
					q_reg[3][col_cntr] <= sum_mult_res;
				else
					q_reg[3][col_cntr] <= q_reg[3][col_cntr];
			end
			default: begin
				for(j=0; j<8; j+=1) begin
					q_reg[3][j] <= q_reg[3][j];
				end
			end
		endcase
	end
end

always @(posedge q_clk[4] or negedge rst_n) begin
	if(!rst_n) begin	
		for(j=0; j<8; j+=1) begin
			q_reg[4][j] <= 0;
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(j=0; j<8; j+=1) begin
					q_reg[4][j] <= 0;
				end
			end
			READ_K: begin
				if(row_cntr == 4)
					q_reg[4][col_cntr] <= sum_mult_res;
				else
					q_reg[4][col_cntr] <= q_reg[4][col_cntr];
			end
			default: begin
				for(j=0; j<8; j+=1) begin
					q_reg[4][j] <= q_reg[4][j];
				end
			end
		endcase
	end
end

always @(posedge q_clk[5] or negedge rst_n) begin
	if(!rst_n) begin	
		for(j=0; j<8; j+=1) begin
			q_reg[5][j] <= 0;
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(j=0; j<8; j+=1) begin
					q_reg[5][j] <= 0;
				end
			end
			READ_K: begin
				if(row_cntr == 5)
					q_reg[5][col_cntr] <= sum_mult_res;
				else
					q_reg[5][col_cntr] <= q_reg[5][col_cntr];
			end
			default: begin
				for(j=0; j<8; j+=1) begin
					q_reg[5][j] <= q_reg[5][j];
				end
			end
		endcase
	end
end

always @(posedge q_clk[6] or negedge rst_n) begin
	if(!rst_n) begin	
		for(j=0; j<8; j+=1) begin
			q_reg[6][j] <= 0;
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(j=0; j<8; j+=1) begin
					q_reg[6][j] <= 0;
				end
			end
			READ_K: begin
				if(row_cntr == 6)
					q_reg[6][col_cntr] <= sum_mult_res;
				else
					q_reg[6][col_cntr] <= q_reg[6][col_cntr];
			end
			default: begin
				for(j=0; j<8; j+=1) begin
					q_reg[6][j] <= q_reg[6][j];
				end
			end
		endcase
	end
end

always @(posedge q_clk[7] or negedge rst_n) begin
	if(!rst_n) begin	
		for(j=0; j<8; j+=1) begin
			q_reg[7][j] <= 0;
		end
	end
	else begin
		case(current_state)
			IDLE: begin
				for(j=0; j<8; j+=1) begin
					q_reg[7][j] <= 0;
				end
			end
			READ_K: begin
				if(row_cntr == 7)
					q_reg[7][col_cntr] <= sum_mult_res;
				else
					q_reg[7][col_cntr] <= q_reg[7][col_cntr];
			end
			default: begin
				for(j=0; j<8; j+=1) begin
					q_reg[7][j] <= q_reg[7][j];
				end
			end
		endcase
	end
end




//===============================================================
//                       Output
//===============================================================

always @(posedge out_clk or negedge rst_n) begin
	if(!rst_n) begin
		out_valid <= 0;
		out_data <= 0;
	end
	else begin
		out_valid <= out_valid_reg;
		out_data <= out_data_reg;
	end
end

always @(*) begin
	if(current_state == OUTPUT)	begin
		out_valid_reg = 1;
		out_data_reg = sum_mult_res;
	end
	else begin
		out_valid_reg = 0;
		out_data_reg = 0;
	end
end

//===============================================================
//                       Module
//===============================================================


//ina for 38x18 mult
always @(*) begin
	for(i=0; i<8; i+=1) mult_39x19_ina[i] = 0;

	case(current_state)
		IDLE: begin
			for(i=0; i<8; i+=1) mult_39x19_ina[i] = 0;
		end
		READ_K: begin
			for(i=0; i<8; i+=1) mult_39x19_ina[i] = in_data_reg[row_cntr][i];
		end
		READ_V: begin
			for(i=0; i<8; i+=1) mult_39x19_ina[i] = q_reg[row_cntr][i];
		end
		OUTPUT: begin
			for(i=0; i<8; i+=1) begin
                if(i < t_reg)
                    mult_39x19_ina[i] = a_reg[row_cntr][i];
                else
                    mult_39x19_ina[i] = 0;
            end
		end
		default: begin
			for(i=0; i<8; i+=1) mult_39x19_ina[i] = 0;//(cg_en) ? 0 : q_reg[row_cntr][i];//{13{col_cntr}};
		end
	endcase
end

//inb for mult38x18
always @(*) begin
	for(i=0; i<8; i+=1) mult_39x19_inb[i] = 0;
	case(current_state)
		IDLE: begin
			for(i=0; i<8; i+=1) mult_39x19_inb[i] = 0;
		end
		READ_K: begin
			for(i=0; i<8; i+=1) mult_39x19_inb[i] = v_reg[i][col_cntr];
		end
		READ_V: begin
			for(i=0; i<8; i+=1) mult_39x19_inb[i] = k_reg[col_cntr][i];
		end
		OUTPUT: begin
			for(i=0; i<8; i+=1) begin 
                if(i < t_reg)
                    mult_39x19_inb[i] = v_reg[i][col_cntr];
                else
                    mult_39x19_inb[i] = 0;
            end
		end
		default: begin
			for(i=0; i<8; i+=1) mult_39x19_inb[i] = 0;//(cg_en) ? 0: k_reg[col_cntr][i];//{{6{col_cntr}}, col_cntr[0]}; 
		end
	endcase
end

//ina for mult8x8
always @(*) begin
	case(current_state)
		READ_K, READ_V: begin
			for(i=0; i<8; i+=1) mult_8x8_ina[i] = in_data_reg[i][row_cntr];
		end
		default: begin
			for(i=0; i<8; i+=1) mult_8x8_ina[i] = 0;//(cg_en) ? 0 : {{2{col_cntr}}, col_cntr[1:0]};
		end
	endcase
end

//inb for mult8x8
always @(*) begin
	case(current_state)
		READ_K: begin
			for(i=0; i<8; i+=1) mult_8x8_inb[i] = w_K;
		end
		READ_V: begin
			for(i=0; i<8; i+=1) mult_8x8_inb[i] = w_V;
		end
		default: begin
			for(i=0; i<8; i+=1) mult_8x8_inb[i] = 0;//(cg_en) ? 0 : {{2{col_cntr}}, col_cntr[1:0]};
		end
	endcase
end

//for summing matrix mult
always @(*) begin
	case(current_state)
		READ_K, READ_V: begin
			for(i=0; i<8; i+=1) mat_mult_res[i] = mult_39x19_out[i];
		end
		OUTPUT: begin
			for(i=0; i<8; i+=1) begin 
				if(i > t_reg-1)
					mat_mult_res[i] = 0;
				else
					mat_mult_res[i] = mult_39x19_out[i];
			end
		end
		default: begin
			for(i=0; i<8; i+=1) mat_mult_res[i] = 0;//(cg_en) ? 0 : power_mult_8x8_out[i];
		end
	endcase
end

//in for rns
always @(*) begin
	case(current_state)
		READ_V, OUTPUT: begin
			rns_in = a_reg[row_cntr_delay][col_cntr_delay];
		end
		default: begin
			rns_in = (cg_en) ? 0 : v_reg[row_cntr][col_cntr];
		end
	endcase
end

Mult_39x19 big_mult0(.in_a(mult_39x19_ina[0]), .in_b(mult_39x19_inb[0]), .out(mult_39x19_out[0]));
Mult_39x19 big_mult1(.in_a(mult_39x19_ina[1]), .in_b(mult_39x19_inb[1]), .out(mult_39x19_out[1]));
Mult_39x19 big_mult2(.in_a(mult_39x19_ina[2]), .in_b(mult_39x19_inb[2]), .out(mult_39x19_out[2]));
Mult_39x19 big_mult3(.in_a(mult_39x19_ina[3]), .in_b(mult_39x19_inb[3]), .out(mult_39x19_out[3]));
Mult_39x19 big_mult4(.in_a(mult_39x19_ina[4]), .in_b(mult_39x19_inb[4]), .out(mult_39x19_out[4]));
Mult_39x19 big_mult5(.in_a(mult_39x19_ina[5]), .in_b(mult_39x19_inb[5]), .out(mult_39x19_out[5]));
Mult_39x19 big_mult6(.in_a(mult_39x19_ina[6]), .in_b(mult_39x19_inb[6]), .out(mult_39x19_out[6]));
Mult_39x19 big_mult7(.in_a(mult_39x19_ina[7]), .in_b(mult_39x19_inb[7]), .out(mult_39x19_out[7]));

Mult_8x8 small_mult0(.in_a(mult_8x8_ina[0]), .in_b(mult_8x8_inb[0]), .out(mult_8x8_out[0]));
Mult_8x8 small_mult1(.in_a(mult_8x8_ina[1]), .in_b(mult_8x8_inb[1]), .out(mult_8x8_out[1]));
Mult_8x8 small_mult2(.in_a(mult_8x8_ina[2]), .in_b(mult_8x8_inb[2]), .out(mult_8x8_out[2]));
Mult_8x8 small_mult3(.in_a(mult_8x8_ina[3]), .in_b(mult_8x8_inb[3]), .out(mult_8x8_out[3]));
Mult_8x8 small_mult4(.in_a(mult_8x8_ina[4]), .in_b(mult_8x8_inb[4]), .out(mult_8x8_out[4]));
Mult_8x8 small_mult5(.in_a(mult_8x8_ina[5]), .in_b(mult_8x8_inb[5]), .out(mult_8x8_out[5]));
Mult_8x8 small_mult6(.in_a(mult_8x8_ina[6]), .in_b(mult_8x8_inb[6]), .out(mult_8x8_out[6]));
Mult_8x8 small_mult7(.in_a(mult_8x8_ina[7]), .in_b(mult_8x8_inb[7]), .out(mult_8x8_out[7]));

Sum_mat_mult sum_mult(.in_a(mat_mult_res[0]), .in_b(mat_mult_res[1]), .in_c(mat_mult_res[2]), .in_d(mat_mult_res[3]), .in_e(mat_mult_res[4]), .in_f(mat_mult_res[5]), .in_g(mat_mult_res[6]), .in_h(mat_mult_res[7]), .out(sum_mult_res));
Relu_and_scale rns(.in(rns_in), .out(rns_out));


//===============================================================
//                       Clock Gating
//===============================================================
//ctrl for output
always @(*) begin
    if(current_state == OUTPUT || current_state == IDLE) 
        out_ctrl = 0;
    else
        out_ctrl = cg_en;
end

//ctrl for t
always @(*) begin
    if(current_state == IDLE) 
        t_ctrl = 0;
    else
        t_ctrl = cg_en;
end

//ctrl for a
always @(*) begin
	case(current_state)
		IDLE: begin
			for(i=0; i<8; i+=1) a_ctrl[i] = 0;
		end
		READ_V: begin
			for(i=0; i<8; i+=1) begin
				if(i == row_cntr || i == row_cntr_delay)
					a_ctrl[i] = 0;
				else
					a_ctrl[i] = cg_en;
			end
		end
		OUTPUT: begin
			for(i=0; i<7; i+=1)	a_ctrl[i] = cg_en;
			if(row_cntr == 7 || row_cntr_delay == 7)
				a_ctrl[7] = 0;
			else
				a_ctrl[7] = cg_en;
		end
		default: begin
			for(i=0; i<8; i+=1)	a_ctrl[i] = cg_en;
		end
	endcase
end

//q ctrl
always @(*) begin
	case(current_state)	
		IDLE: begin
			for(i=0; i<8; i+=1) q_ctrl[i] = 0;
		end
		READ_K: begin
			for(i=0; i<8; i+=1) begin
				if(i == row_cntr)
					q_ctrl[i] = 0;
				else
					q_ctrl[i] = cg_en;
			end
		end
		default: begin
			for(i=0; i<8; i+=1) q_ctrl[i] = cg_en;
		end
	endcase
end


GATED_OR GATED_out(.CLOCK(clk), .SLEEP_CTRL(out_ctrl), .RST_N(rst_n), .CLOCK_GATED(out_clk));
GATED_OR GATED_t(.CLOCK(clk), .SLEEP_CTRL(t_ctrl), .RST_N(rst_n), .CLOCK_GATED(t_clk));

GATED_OR GATED_a0(.CLOCK(clk), .SLEEP_CTRL(a_ctrl[0]), .RST_N(rst_n), .CLOCK_GATED(a_clk[0]));
GATED_OR GATED_a1(.CLOCK(clk), .SLEEP_CTRL(a_ctrl[1]), .RST_N(rst_n), .CLOCK_GATED(a_clk[1]));
GATED_OR GATED_a2(.CLOCK(clk), .SLEEP_CTRL(a_ctrl[2]), .RST_N(rst_n), .CLOCK_GATED(a_clk[2]));
GATED_OR GATED_a3(.CLOCK(clk), .SLEEP_CTRL(a_ctrl[3]), .RST_N(rst_n), .CLOCK_GATED(a_clk[3]));
GATED_OR GATED_a4(.CLOCK(clk), .SLEEP_CTRL(a_ctrl[4]), .RST_N(rst_n), .CLOCK_GATED(a_clk[4]));
GATED_OR GATED_a5(.CLOCK(clk), .SLEEP_CTRL(a_ctrl[5]), .RST_N(rst_n), .CLOCK_GATED(a_clk[5]));
GATED_OR GATED_a6(.CLOCK(clk), .SLEEP_CTRL(a_ctrl[6]), .RST_N(rst_n), .CLOCK_GATED(a_clk[6]));
GATED_OR GATED_a7(.CLOCK(clk), .SLEEP_CTRL(a_ctrl[7]), .RST_N(rst_n), .CLOCK_GATED(a_clk[7]));

GATED_OR GATED_q0(.CLOCK(clk), .SLEEP_CTRL(q_ctrl[0]), .RST_N(rst_n), .CLOCK_GATED(q_clk[0]));
GATED_OR GATED_q1(.CLOCK(clk), .SLEEP_CTRL(q_ctrl[1]), .RST_N(rst_n), .CLOCK_GATED(q_clk[1]));
GATED_OR GATED_q2(.CLOCK(clk), .SLEEP_CTRL(q_ctrl[2]), .RST_N(rst_n), .CLOCK_GATED(q_clk[2]));
GATED_OR GATED_q3(.CLOCK(clk), .SLEEP_CTRL(q_ctrl[3]), .RST_N(rst_n), .CLOCK_GATED(q_clk[3]));
GATED_OR GATED_q4(.CLOCK(clk), .SLEEP_CTRL(q_ctrl[4]), .RST_N(rst_n), .CLOCK_GATED(q_clk[4]));
GATED_OR GATED_q5(.CLOCK(clk), .SLEEP_CTRL(q_ctrl[5]), .RST_N(rst_n), .CLOCK_GATED(q_clk[5]));
GATED_OR GATED_q6(.CLOCK(clk), .SLEEP_CTRL(q_ctrl[6]), .RST_N(rst_n), .CLOCK_GATED(q_clk[6]));
GATED_OR GATED_q7(.CLOCK(clk), .SLEEP_CTRL(q_ctrl[7]), .RST_N(rst_n), .CLOCK_GATED(q_clk[7]));
//GATED_OR GATED_k(.CLOCK(clk), .SLEEP_CTRL(k_ctrl), .RST_N(rst_n), .CLOCK_GATED(k_clk));
//GATED_OR GATED_q(.CLOCK(clk), .SLEEP_CTRL(q_ctrl), .RST_N(rst_n), .CLOCK_GATED(q_clk));

endmodule

module Mult_39x19(in_a, in_b, out);
	input signed [38:0] in_a;
	input signed [18:0] in_b;
	output signed [56:0] out;

	assign out = in_a * in_b;
endmodule

module Mult_8x8(in_a, in_b, out);
	input signed [7:0] in_a;
	input signed [7:0] in_b;
	output signed [15:0] out;

	assign out = in_a * in_b;
endmodule

module Sum_mat_mult(in_a, in_b, in_c, in_d, in_e, in_f, in_g, in_h, out);
	input signed [56:0] in_a, in_b, in_c, in_d, in_e, in_f, in_g, in_h;
	output signed [63:0] out;
	assign out = in_a + in_b + in_c + in_d + in_e + in_f + in_g + in_h;
endmodule

module Relu_and_scale(in, out);
	input signed [38:0] in;
	output reg signed [38:0] out;
	always @(*) begin
		if(in > 0)
			out = in/3;
		else
			out = 0;
	end
endmodule
