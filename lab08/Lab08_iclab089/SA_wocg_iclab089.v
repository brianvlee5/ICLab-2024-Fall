/**************************************************************************/
// Copyright (c) 2024, OASIS Lab
// MODULE: SA
// FILE NAME: SA_wocg.v
// VERSRION: 1.0
// DATE: Nov 06, 2024
// AUTHOR: Yen-Ning Tung, NYCU AIG
// CODE TYPE: RTL or Behavioral Level (Verilog)
// DESCRIPTION: 2024 Spring IC Lab / Exersise Lab08 / SA_wocg
// MODIFICATION HISTORY:
// Date                 Description
// 
/**************************************************************************/

module SA(
    //Input signals
    clk,
    rst_n,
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

reg signed [7:0]  power_mult_8x8_ina [0:7];
reg signed [7:0]  power_mult_8x8_inb [0:7];
reg signed [15:0] power_mult_8x8_out [0:7];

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
always @(posedge clk or negedge rst_n) begin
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



//===============================================================
//                       Output
//===============================================================

always @(posedge clk or negedge rst_n) begin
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
			for(i=0; i<8; i+=1) mult_39x19_ina[i] = 0;//q_reg[row_cntr][i];//{13{col_cntr}};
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
			for(i=0; i<8; i+=1) mult_39x19_inb[i] = 0;//k_reg[col_cntr][i];//{{6{col_cntr}}, col_cntr[0]}; 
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
			for(i=0; i<8; i+=1) mult_8x8_ina[i] = 0;//{{2{col_cntr}}, col_cntr[1:0]};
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
			for(i=0; i<8; i+=1) mult_8x8_inb[i] = 0;//{{2{col_cntr}}, col_cntr[1:0]};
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
			for(i=0; i<8; i+=1) mat_mult_res[i] = 0;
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
			rns_in = v_reg[row_cntr][col_cntr];
		end
	endcase
end

//in for power mult
always @(*) begin
	case(current_state)
		READ_K, READ_V: begin
			for(i=0; i<8; i+=1) power_mult_8x8_ina[i] = in_data_reg[i][row_cntr];
		end
		default: begin
			for(i=0; i<8; i+=1) power_mult_8x8_ina[i] = 0;//{{2{col_cntr}}, col_cntr[1:0]};
		end
	endcase
end

always @(*) begin
	case(current_state)
		READ_K: begin
			for(i=0; i<8; i+=1) power_mult_8x8_inb[i] = w_K;
		end
		READ_V: begin
			for(i=0; i<8; i+=1) power_mult_8x8_inb[i] = w_V;
		end
		default: begin
			for(i=0; i<8; i+=1) power_mult_8x8_inb[i] = 0;//{{2{col_cntr}}, col_cntr[1:0]};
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
