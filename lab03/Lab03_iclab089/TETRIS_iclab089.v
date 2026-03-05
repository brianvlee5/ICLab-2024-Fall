/**************************************************************************/
// Copyright (c) 2024, OASIS Lab
// MODULE: TETRIS
// FILE NAME: TETRIS.v
// VERSRION: 1.0
// DATE: August 15, 2024
// AUTHOR: Yu-Hsuan Hsu, NYCU IEE
// DESCRIPTION: ICLAB2024FALL / LAB3 / TETRIS
// MODIFICATION HISTORY:
// Date                 Description
// 
/**************************************************************************/
module TETRIS (
	//INPUT
	rst_n,
	clk,
	in_valid,
	tetrominoes,
	position,
	//OUTPUT
	tetris_valid,
	score_valid,
	fail,
	score,
	tetris
);

//---------------------------------------------------------------------
//   PORT DECLARATION          
//---------------------------------------------------------------------
input				rst_n, clk, in_valid;
input		[2:0]	tetrominoes;
input		[2:0]	position;
output reg			tetris_valid, score_valid, fail;
output reg	[3:0]	score;
output reg 	[71:0]	tetris;


//---------------------------------------------------------------------
//   PARAMETER & INTEGER DECLARATION
//---------------------------------------------------------------------

parameter IDLE = 3'd0;
parameter PLACE_TETRO = 3'd1;
parameter CHECK_FAIL = 3'd3;
parameter END_ROUND = 3'd2;
parameter END_GAME = 3'd4;


//---------------------------------------------------------------------
//   REG & WIRE DECLARATION
//---------------------------------------------------------------------

reg [2:0] current_state, next_state;
reg [5:0] tetris_FF [0:15];
reg [5:0] tetris_next;
reg [3:0] score_FF;
reg [3:0] max_idx [0:5];
reg [4:0] input_cntr;

reg [15:0] t_for_shift [0:5];
wire fail_signal;//for detecting if fail
wire [3:0] clear_state;

reg [3:0] put_at;//which line to put at
reg [3:0] put_at_last;//store the put_at value

reg [3:0] max_comp [0:3];

//---------------------------------------------------------------------
//   DESIGN
//---------------------------------------------------------------------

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
				next_state = PLACE_TETRO;
			else
				next_state = IDLE;
		end
		PLACE_TETRO: begin
			if(fail_signal || input_cntr == 15) 
				next_state = END_GAME;
			else
				next_state = IDLE;
		end
		END_GAME: begin
			next_state = IDLE;
		end
		default next_state = IDLE;
	endcase
end

//always @(*) begin
//	case(current_state)
//		IDLE: begin
//			if(in_valid)
//				next_state = PLACE_TETRO;
//			else
//				next_state = IDLE;
//		end
//		PLACE_TETRO: begin
//			if(fail_signal || input_cntr == 15) 
//				next_state = END_GAME;
//			else
//				next_state = END_ROUND;
//		end
//		END_ROUND: begin
//			next_state = IDLE;
//		end
//		END_GAME: begin
//			next_state = IDLE;
//		end
//		default next_state = IDLE;
//	endcase
//end

//always @(*) begin
//	case(current_state)
//		IDLE: begin
//			if(in_valid)
//				next_state = PLACE_TETRO;
//			else
//				next_state = IDLE;
//		end
//		PLACE_TETRO: begin
//			if(clear_state == 4'b0000) begin
//				if(fail_signal || input_cntr == 15) 
//					next_state = END_GAME;
//				else
//					next_state = END_ROUND;
//			end
//			else
//				next_state = CHECK_FAIL;
//		end
//		CHECK_FAIL: begin
//			if(fail_signal || input_cntr == 15) 
//				next_state = END_GAME;
//			else
//				next_state = END_ROUND;
//		end
//		END_ROUND: begin
//			next_state = IDLE;
//		end
//		END_GAME: begin
//			next_state = IDLE;
//		end
//		default next_state = IDLE;
//	endcase
//end



//---------------------------------------------------------------------
//    update tetro (1st_stage)
//---------------------------------------------------------------------

//always @(*) begin
//	case(current_state)	
//		PLACE_TETRO: begin
//			for(integer i=0; i<13; i+=1) begin
//				case(clear_state)
//					4'b0001: begin
//						if(i >= put_at_last)
//							tetris_next[i] = tetris_FF[i+1];
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b0010: begin
//						if(i >= put_at_last+1)
//							tetris_next[i] = tetris_FF[i+1];
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b0011: begin
//						if(i >= put_at_last)
//							tetris_next[i] = tetris_FF[i+2];
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b0100: begin
//						if(i >= put_at_last+2)
//							tetris_next[i] = tetris_FF[i+1];
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b0101: begin
//						if(i == put_at_last)
//							tetris_next[i] = tetris_FF[i+1];
//						else if(i >= put_at_last+1)
//							tetris_next[i] = tetris_FF[i+2];
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b0110: begin
//						if(i >= put_at_last+1)
//							tetris_next[i] = tetris_FF[i+2];
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b0111: begin
//						if(i >= put_at_last && i <= 12)
//							tetris_next[i] = tetris_FF[i+3];
//						else if(i > 12)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b1000: begin
//						if(i >= put_at_last+3)
//							tetris_next[i] = tetris_FF[i+1];
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b1001: begin
//						if(i == put_at_last || i == put_at_last+1)
//							tetris_next[i] = tetris_FF[i+1]; 
//						else if(i >= put_at_last+2)
//							tetris_next[i] = tetris_FF[i+2];
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b1010: begin
//						if(i == put_at_last+1)
//							tetris_next[i] = tetris_FF[i+1]; 
//						else if(i >= put_at_last+2)
//							tetris_next[i] = tetris_FF[i+2];
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b1011: begin
//						if(i == put_at_last)
//							tetris_next[i] = tetris_FF[i+2]; 
//						else if(i >= put_at_last+1 && i <= 12)
//							tetris_next[i] = tetris_FF[i+3];
//						else if(i > 12)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b1100: begin
//						if(i >= put_at_last+2)
//							tetris_next[i] = tetris_FF[i+2];
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b1101: begin
//						if(i == put_at_last)
//							tetris_next[i] = tetris_FF[i+1];
//						else if(i >= put_at_last+1 && i <= 12)
//							tetris_next[i] = tetris_FF[i+3];
//						else if(i > 12)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b1110: begin
//						if(i >= put_at_last+1 && i <= 12)
//							tetris_next[i] = tetris_FF[i+3];
//						else if(i > 12)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b1111: begin
//						if(i >= put_at_last && i <= 11)
//							tetris_next[i] = tetris_FF[i+4];
//						else if(i > 11)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					default: begin
//						tetris_next[i] = tetris_FF[i];
//					end
//				endcase
//			end
//		end
//		default: begin
//			for(integer i=0; i<13; i+=1) begin
//				tetris_next[i] = tetris_FF[i];
//			end
//		end
//	endcase
//end

//always @(*) begin
//	case(current_state)	
//		PLACE_TETRO: begin
//			for(integer i=0; i<16; i+=1) begin
//				case(clear_state)
//					4'b0001: begin
//						if(i >= put_at_last && i <= 14)
//							tetris_next[i] = tetris_FF[i+1];
//						else if(i > 14)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b0010: begin
//						if(i >= put_at_last+1 && i <= 14)
//							tetris_next[i] = tetris_FF[i+1];
//						else if(i > 14)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b0011: begin
//						if(i >= put_at_last && i <= 13)
//							tetris_next[i] = tetris_FF[i+2];
//						else if(i > 13)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b0100: begin
//						if(i >= put_at_last+2 && i <= 14)
//							tetris_next[i] = tetris_FF[i+1];
//						else if(i > 14)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b0101: begin
//						if(i == put_at_last)
//							tetris_next[i] = tetris_FF[i+1];
//						else if(i >= put_at_last+1 && i <= 13)
//							tetris_next[i] = tetris_FF[i+2];
//						else if(i > 13)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b0110: begin
//						if(i >= put_at_last+1 && i <= 13)
//							tetris_next[i] = tetris_FF[i+2];
//						else if(i > 13)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b0111: begin
//						if(i >= put_at_last && i <= 12)
//							tetris_next[i] = tetris_FF[i+3];
//						else if(i > 12)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b1000: begin
//						if(i >= put_at_last+3 && i <= 14)
//							tetris_next[i] = tetris_FF[i+1];
//						else if(i > 14)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b1001: begin
//						if(i == put_at_last || i == put_at_last+1)
//							tetris_next[i] = tetris_FF[i+1]; 
//						else if(i >= put_at_last+2 && i <= 13)
//							tetris_next[i] = tetris_FF[i+2];
//						else if(i > 13)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b1010: begin
//						if(i == put_at_last+1)
//							tetris_next[i] = tetris_FF[i+1]; 
//						else if(i >= put_at_last+2 && i <= 13)
//							tetris_next[i] = tetris_FF[i+2];
//						else if(i > 13)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b1011: begin
//						if(i == put_at_last)
//							tetris_next[i] = tetris_FF[i+2]; 
//						else if(i >= put_at_last+1 && i <= 12)
//							tetris_next[i] = tetris_FF[i+3];
//						else if(i > 12)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b1100: begin
//						if(i >= put_at_last+2 && i <= 13)
//							tetris_next[i] = tetris_FF[i+2];
//						else if(i > 13)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b1101: begin
//						if(i == put_at_last)
//							tetris_next[i] = tetris_FF[i+1];
//						else if(i >= put_at_last+1 && i <= 12)
//							tetris_next[i] = tetris_FF[i+3];
//						else if(i > 12)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b1110: begin
//						if(i >= put_at_last+1 && i <= 12)
//							tetris_next[i] = tetris_FF[i+3];
//						else if(i > 12)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					4'b1111: begin
//						if(i >= put_at_last && i <= 11)
//							tetris_next[i] = tetris_FF[i+4];
//						else if(i > 11)
//							tetris_next[i] = 6'b000000;
//						else 
//							tetris_next[i] = tetris_FF[i];
//					end
//					default: begin
//						tetris_next[i] = tetris_FF[i];
//					end
//				endcase
//			end
//		end
//		default: begin
//			for(integer i=0; i<16; i+=1) begin
//				tetris_next[i] = tetris_FF[i];
//			end
//		end
//	endcase
//end


always @(*) begin
	if(!rst_n)
		tetris_next = 6'b000000;
	else begin
		case(current_state)	
			PLACE_TETRO: begin
					case(clear_state)
						4'b0001: begin
							tetris_next = tetris_FF[13];
						end
						4'b0010: begin
							tetris_next = tetris_FF[13];
						end
						4'b0011: begin
							tetris_next = tetris_FF[14];
						end
						4'b0100: begin
							tetris_next = tetris_FF[13];
						end
						4'b0101: begin
							tetris_next = tetris_FF[14];
						end
						4'b0110: begin
							tetris_next = tetris_FF[14];
						end
						4'b0111: begin
							tetris_next = tetris_FF[15];
						end
						4'b1000: begin
							tetris_next = tetris_FF[13];
						end
						4'b1001: begin
							tetris_next = tetris_FF[14];
						end
						4'b1010: begin
							tetris_next = tetris_FF[14];
						end
						4'b1011: begin
							tetris_next = tetris_FF[15];
						end
						4'b1100: begin
							tetris_next = tetris_FF[14];
						end
						4'b1101: begin
							tetris_next = tetris_FF[15];
						end
						4'b1110: begin
							tetris_next = tetris_FF[15];
						end
						4'b1111: begin
							tetris_next = 6'b000000;
						end
						default: begin
							tetris_next = tetris_FF[12];
						end
					endcase
			end
			default: begin
				tetris_next = tetris_FF[12];
			end
		endcase
	end
end

always @(posedge clk or negedge rst_n) begin
	if(!rst_n) begin
		for(integer i=0; i<16; i+=1) begin
			tetris_FF[i] <= 6'b000000;
		end
	end
	else begin
		case(current_state)	
			IDLE: begin
				if(in_valid) begin
					case(tetrominoes)
    	        		3'd0: begin
    	        		    tetris_FF[put_at][position] <= 1;
    	        		    tetris_FF[put_at][position+1] <= 1;
    	        		    tetris_FF[put_at+1][position] <= 1;
    	        		    tetris_FF[put_at+1][position+1] <= 1;
    	        		end
    	        		3'd1: begin
    	        		    tetris_FF[put_at][position] <= 1;
    	        		    tetris_FF[put_at+1][position] <= 1;
    	        		    tetris_FF[put_at+2][position] <= 1;
    	        		    tetris_FF[put_at+3][position] <= 1;
    	        		end
    	        		3'd2: begin
    	        		    tetris_FF[put_at][position] <= 1;
    	        		    tetris_FF[put_at][position+1] <= 1;
    	        		    tetris_FF[put_at][position+2] <= 1;
    	        		    tetris_FF[put_at][position+3] <= 1;
    	        		end
    	        		3'd3: begin
    	        		    tetris_FF[put_at][position+1] <= 1;
    	        		    tetris_FF[put_at+1][position+1] <= 1;
    	        		    tetris_FF[put_at+2][position+1] <= 1;
    	        		    tetris_FF[put_at+2][position] <= 1;
    	        		end
    	        		3'd4: begin
    	        		    tetris_FF[put_at][position] <= 1;
    	        		    tetris_FF[put_at+1][position] <= 1;
    	        		    tetris_FF[put_at+1][position+1] <= 1;
    	        		    tetris_FF[put_at+1][position+2] <= 1;
    	        		end
    	        		3'd5: begin
    	        		    tetris_FF[put_at][position] <= 1;
    	        		    tetris_FF[put_at][position+1] <= 1;
    	        		    tetris_FF[put_at+1][position] <= 1;
    	        		    tetris_FF[put_at+2][position] <= 1;
    	        		end
    	        		3'd6: begin
    	        		    tetris_FF[put_at][position+1] <= 1;
    	        		    tetris_FF[put_at+1][position+1] <= 1;
    	        		    tetris_FF[put_at+1][position] <= 1;
    	        		    tetris_FF[put_at+2][position] <= 1;
    	        		end
    	        		3'd7: begin
    	        		    tetris_FF[put_at][position] <= 1;
    	        		    tetris_FF[put_at][position+1] <= 1;
    	        		    tetris_FF[put_at+1][position+1] <= 1;
    	        		    tetris_FF[put_at+1][position+2] <= 1;
    	        		end
						default: begin
							tetris_FF <= tetris_FF;
						end
					endcase
				end
				else
					tetris_FF <= tetris_FF;
			end
			PLACE_TETRO: begin
				for(integer i=0; i<16; i+=1) begin
					//tetris_FF[i] <= tetris_next[i];	
					case(clear_state)
						4'b0001: begin
							if(i >= put_at_last && i <= 14)
								tetris_FF[i] <= tetris_FF[i+1];
							else if(i > 14)
								tetris_FF[i] <= 6'b000000;
							else 
								tetris_FF[i] <= tetris_FF[i];
						end
						4'b0010: begin
							if(i >= put_at_last+1 && i <= 14)
								tetris_FF[i] <= tetris_FF[i+1];
							else if(i > 14)
								tetris_FF[i] <= 6'b000000;
							else 
								tetris_FF[i] <= tetris_FF[i];
						end
						4'b0011: begin
							if(i >= put_at_last && i <= 13)
								tetris_FF[i] <= tetris_FF[i+2];
							else if(i > 13)
								tetris_FF[i] <= 6'b000000;
							else 
								tetris_FF[i] <= tetris_FF[i];
						end
						4'b0100: begin
							if(i >= put_at_last+2 && i <= 14)
								tetris_FF[i] <= tetris_FF[i+1];
							else if(i > 14)
								tetris_FF[i] <= 6'b000000;
							else 
								tetris_FF[i] <= tetris_FF[i];
						end
						4'b0101: begin
							if(i == put_at_last)
								tetris_FF[i] <= tetris_FF[i+1];
							else if(i >= put_at_last+1 && i <= 13)
								tetris_FF[i] <= tetris_FF[i+2];
							else if(i > 13)
								tetris_FF[i] <= 6'b000000;
							else 
								tetris_FF[i] <= tetris_FF[i];
						end
						4'b0110: begin
							if(i >= put_at_last+1 && i <= 13)
								tetris_FF[i] <= tetris_FF[i+2];
							else if(i > 13)
								tetris_FF[i] <= 6'b000000;
							else 
								tetris_FF[i] <= tetris_FF[i];
						end
						4'b0111: begin
							if(i >= put_at_last && i <= 12)
								tetris_FF[i] <= tetris_FF[i+3];
							else if(i > 12)
								tetris_FF[i] <= 6'b000000;
							else 
								tetris_FF[i] <= tetris_FF[i];
						end
						4'b1000: begin
							if(i >= put_at_last+3 && i <= 14)
								tetris_FF[i] <= tetris_FF[i+1];
							else if(i > 14)
								tetris_FF[i] <= 6'b000000;
							else 
								tetris_FF[i] <= tetris_FF[i];
						end
						4'b1001: begin
							if(i == put_at_last || i == put_at_last+1)
								tetris_FF[i] <= tetris_FF[i+1]; 
							else if(i >= put_at_last+2 && i <= 13)
								tetris_FF[i] <= tetris_FF[i+2];
							else if(i > 13)
								tetris_FF[i] <= 6'b000000;
							else 
								tetris_FF[i] <= tetris_FF[i];
						end
						4'b1010: begin
							if(i == put_at_last+1)
								tetris_FF[i] <= tetris_FF[i+1]; 
							else if(i >= put_at_last+2 && i <= 13)
								tetris_FF[i] <= tetris_FF[i+2];
							else if(i > 13)
								tetris_FF[i] <= 6'b000000;
							else 
								tetris_FF[i] <= tetris_FF[i];
						end
						4'b1011: begin
							if(i == put_at_last)
								tetris_FF[i] <= tetris_FF[i+2]; 
							else if(i >= put_at_last+1 && i <= 12)
								tetris_FF[i] <= tetris_FF[i+3];
							else if(i > 12)
								tetris_FF[i] <= 6'b000000;
							else 
								tetris_FF[i] <= tetris_FF[i];
						end
						4'b1100: begin
							if(i >= put_at_last+2 && i <= 13)
								tetris_FF[i] <= tetris_FF[i+2];
							else if(i > 13)
								tetris_FF[i] <= 6'b000000;
							else 
								tetris_FF[i] <= tetris_FF[i];
						end
						4'b1101: begin
							if(i == put_at_last)
								tetris_FF[i] <= tetris_FF[i+1];
							else if(i >= put_at_last+1 && i <= 12)
								tetris_FF[i] <= tetris_FF[i+3];
							else if(i > 12)
								tetris_FF[i] <= 6'b000000;
							else 
								tetris_FF[i] <= tetris_FF[i];
						end
						4'b1110: begin
							if(i >= put_at_last+1 && i <= 12)
								tetris_FF[i] <= tetris_FF[i+3];
							else if(i > 12)
								tetris_FF[i] <= 6'b000000;
							else 
								tetris_FF[i] <= tetris_FF[i];
						end
						4'b1111: begin
							if(i >= put_at_last && i <= 11)
								tetris_FF[i] <= tetris_FF[i+4];
							else if(i > 11)
								tetris_FF[i] <= 6'b000000;
							else 
								tetris_FF[i] <= tetris_FF[i];
						end
						default: begin
							tetris_FF[i] <= tetris_FF[i];
						end
					endcase
				end
			end
			END_GAME: begin
				for(integer i=0; i<16; i+=1) begin
					tetris_FF[i] <= 6'b000000;
				end
			end
			default: tetris_FF <= tetris_FF;
		endcase
	end
	//if(in_valid) begin
	//	$display("%d %d", tetrominoes, position);	
 //		for(integer i=11; i>=0; i=i-1) begin
 //	 		$display("%d %d %d %d %d %d", tetris_FF[i][0], tetris_FF[i][1], tetris_FF[i][2], tetris_FF[i][3], tetris_FF[i][4], tetris_FF[i][5]);
 //	 	end
	//	$display("");
	//end
end

always @(posedge clk or negedge rst_n) begin
	if(!rst_n)
		score_FF <= 4'd0;
	else begin
		case(current_state)
			PLACE_TETRO: begin
				case(clear_state)
					4'b0001: begin
						score_FF <= score_FF+1;
					end
					4'b0010: begin
						score_FF <= score_FF+1;
					end
					4'b0011: begin
						score_FF <= score_FF+2;
					end
					4'b0100: begin
						score_FF <= score_FF+1;
					end
					4'b0101: begin
						score_FF <= score_FF+2;
					end
					4'b0110: begin
						score_FF <= score_FF+2;
					end
					4'b0111: begin
						score_FF <= score_FF+3;
					end
					4'b1000: begin
						score_FF <= score_FF+1;
					end
					4'b1001: begin
						score_FF <= score_FF+2;
					end
					4'b1010: begin
						score_FF <= score_FF+2;
					end
					4'b1011: begin
						score_FF <= score_FF+3;
					end
					4'b1100: begin
						score_FF <= score_FF+2;
					end
					4'b1101: begin
						score_FF <= score_FF+3;
					end
					4'b1110: begin
						score_FF <= score_FF+3;
					end
					4'b1111: begin
						score_FF <= score_FF+4;
					end
					default: score_FF <= score_FF;
				endcase
			end
			END_GAME: begin
				score_FF <= 4'd0;
			end
			default: begin
				score_FF <= score_FF;
			end
		endcase
	end

end

always @(posedge clk) begin
	if(in_valid) 
		put_at_last <= put_at;
	else 
		put_at_last <= put_at_last;
end

always @(posedge clk or negedge rst_n) begin
	if(!rst_n)
		input_cntr <= 5'b00000;
	else if(input_cntr == 16)
		input_cntr <= 5'b00000;
	else begin
		case(current_state)	
			PLACE_TETRO:
				input_cntr <= input_cntr + 1;
			END_GAME:
				input_cntr <= 5'b00000;
			default:
				input_cntr <= input_cntr;
		endcase
	end
end


//max_idx
always @(*) begin
	//genvar i;
	//generate
		for(integer i=0; i<6; i+=1) begin
			max_idx[i] = findHighestColumn({tetris_FF[11][i], tetris_FF[10][i], tetris_FF[9][i], tetris_FF[8][i], tetris_FF[7][i], tetris_FF[6][i], tetris_FF[5][i], tetris_FF[4][i], tetris_FF[3][i], tetris_FF[2][i], tetris_FF[1][i], tetris_FF[0][i]});
		end
	//endgenerate
end

//put at
always @(*) begin
    if (in_valid) begin
        case (tetrominoes)
            3'd0: begin
                // Use Max_2_Bit for two consecutive indices
				max_comp[0] = max_idx[position];
				max_comp[1] = max_idx[position+1];
				max_comp[2] = 0;
				max_comp[3] = 0;
            end
            3'd1: begin
                // Single index for tetromino type 1
				max_comp[0] = max_idx[position];
				max_comp[1] = 0;
				max_comp[2] = 0;
				max_comp[3] = 0;
            end
            3'd2: begin
                // Use Max_4_Bit for four consecutive indices, similar to Max_2_Bit
				max_comp[0] = max_idx[position];
				max_comp[1] = max_idx[position+1];
				max_comp[2] = max_idx[position+2];
				max_comp[3] = max_idx[position+3];
            end
            3'd3: begin
                // Use Max_2_Bit with adjusted index for tetromino type 3
				if(max_idx[position] == 1) begin
					max_comp[0] = 0;
				end
				else if(max_idx[position] == 0) begin
					max_comp[0] = 0;
				end
				else begin
					max_comp[0] = max_idx[position]-2;
				end
				max_comp[1] = max_idx[position+1];
				max_comp[2] = 0;
				max_comp[3] = 0;
            end
            3'd4: begin
                // Use Max_3_Bit with adjusted indices for tetromino type 4
				max_comp[0] = max_idx[position];
				max_comp[1] = max_idx[position+1]>0 ? max_idx[position+1] - 1 : max_idx[position+1];
				max_comp[2] = max_idx[position+2]>0 ? max_idx[position+2] - 1 : max_idx[position+2];
				max_comp[3] = 0;
            end
            3'd5: begin
                // Use Max_2_Bit for tetromino type 5
				max_comp[0] = max_idx[position];
				max_comp[1] = max_idx[position+1];
				max_comp[2] = 0;
				max_comp[3] = 0;
            end
            3'd6: begin
                // Use Max_2_Bit with adjusted index for tetromino type 6
				max_comp[0] = max_idx[position]>0 ? max_idx[position] - 1 : max_idx[position];
				max_comp[1] = max_idx[position+1];
				max_comp[2] = 0;
				max_comp[3] = 0;
            end
            3'd7: begin
                // Use Max_3_Bit with adjusted third index for tetromino type 7
				max_comp[0] = max_idx[position];
				max_comp[1] = max_idx[position+1];
				max_comp[2] = max_idx[position+2]>0 ? max_idx[position+2] - 1 : max_idx[position+2];
				max_comp[3] = 0;
            end
            default: begin
				max_comp[0] = 0;
				max_comp[1] = 0;
				max_comp[2] = 0;
				max_comp[3] = 0;
            end
        endcase
		put_at = Max_4_Bit(max_comp[0], max_comp[1], max_comp[2], max_comp[3]);
		//$display("putat:%d", put_at);
    end
    else begin
        put_at = 0;
    end
end
//always @(*) begin
//    if (in_valid) begin
//        case (tetrominoes)
//            3'd0: begin
//                // Use Max_2_Bit for two consecutive indices
//                put_at = Max_2_Bit(max_idx[position], max_idx[position+1]);
//            end
//            3'd1: begin
//                // Single index for tetromino type 1
//                put_at = max_idx[position];
//            end
//            3'd2: begin
//                // Use Max_4_Bit for four consecutive indices, similar to Max_2_Bit
//                put_at = Max_4_Bit(max_idx[position], max_idx[position+1], max_idx[position+2], max_idx[position+3]);
//            end
//            3'd3: begin
//                // Use Max_2_Bit with adjusted index for tetromino type 3
//				if(max_idx[position] == 1)
//                	put_at = Max_2_Bit(0, max_idx[position+1]);
//				else if(max_idx[position] == 0)
//                	put_at = Max_2_Bit(0, max_idx[position+1]);
//				else
//                	put_at = Max_2_Bit(max_idx[position] - 2 , max_idx[position+1]);
//            end
//            3'd4: begin
//                // Use Max_3_Bit with adjusted indices for tetromino type 4
//                put_at = Max_3_Bit(max_idx[position], 
//                                  (max_idx[position+1] > 0) ? max_idx[position+1] - 1 : max_idx[position+1], 
//                                  (max_idx[position+2] > 0) ? max_idx[position+2] - 1 : max_idx[position+2]);
//            end
//            3'd5: begin
//                // Use Max_2_Bit for tetromino type 5
//                put_at = Max_2_Bit(max_idx[position], max_idx[position+1]);
//            end
//            3'd6: begin
//                // Use Max_2_Bit with adjusted index for tetromino type 6
//                put_at = Max_2_Bit((max_idx[position] > 0) ? max_idx[position] - 1 : max_idx[position], max_idx[position+1]);
//            end
//            3'd7: begin
//                // Use Max_3_Bit with adjusted third index for tetromino type 7
//                put_at = Max_3_Bit(max_idx[position], max_idx[position+1], 
//                                  (max_idx[position+2] > 0) ? max_idx[position+2] - 1 : max_idx[position+2]);
//            end
//            default: begin
//                // Default case when no valid tetromino type
//                put_at = 0;
//            end
//        endcase
//    end
//    else begin
//        put_at = 0;
//    end
//end
//always @(*) begin
//	if(in_valid) begin
//		case(tetrominoes)
//			3'd0: begin
//				put_at = Max_2_Bit(max_idx[position], max_idx[position+1]);
//			end
//			3'd1: begin
//				put_at = max_idx[position];
//			end
//			3'd2: begin
//				Max_4_Bit(.a(max_idx[position]), .b(max_idx[position+1]), .c(max_idx[position+2]), .d(max_idx[position+3]), .A(put_at));
//			end
//			3'd3: begin
//				Max_2_Bit(.a((max_idx[position]>1) ? max_idx[position]-2 : max_idx[position]), .b(max_idx[position+1]), .A(put_at));
//			end
//			3'd4: begin
//				Max_3_Bit(.a(max_idx[position]), .b((max_idx[position+1]>0) ? max_idx[position+1]-1 : max_idx[position+1]), .c((max_idx[position+2]>0) ? max_idx[position+2]-1 : max_idx[position+2]), .A(put_at));
//			end
//			3'd5: begin
//				Max_2_Bit(.a(max_idx[position]), .b(max_idx[position+1]), .A(put_at));
//			end
//			3'd6: begin
//				Max_2_Bit(.a((max_idx[position]>0) ? max_idx[position]-1 : max_idx[position]), .b(max_idx[position+1]), .A(put_at));
//			end
//			3'd7: begin
//				Max_3_Bit(.a(max_idx[position]), .b(max_idx[position+1]), .c((max_idx[position+2]>0) ? max_idx[position+2]-1 : max_idx[position+2]), .A(put_at));
//			end
//			default: begin
//				put_at = 0;
//			end
//		endcase
//	end
//	else
//		put_at = 0;
//end

//---------------------------------------------------------------------
//    Clear & Fail check (2nd stage)
//---------------------------------------------------------------------


//genvar i_t;
//generate
//always @(*) begin
//	for(integer i=0; i<6; i+=1) begin
//		assign t_for_shift[i] = {tetris_FF[15][i], tetris_FF[14][i], tetris_FF[13][i], tetris_FF[12][i], tetris_FF[11][i], tetris_FF[10][i], tetris_FF[9][i], tetris_FF[8][i], tetris_FF[7][i], tetris_FF[6][i], tetris_FF[5][i], tetris_FF[4][i], tetris_FF[3][i], tetris_FF[2][i], tetris_FF[1][i], tetris_FF[0][i]};
//	end
//end
//endgenerate

//assign fail_signal = (~(tetris_FF[15] == 6'b000000)||~(tetris_FF[14] == 6'b000000)||~(tetris_FF[13] == 6'b000000)||~(tetris_FF[12] == 6'b000000));
assign fail_signal = (~(tetris_next == 6'b000000));
assign clear_state = {(tetris_FF[put_at_last+3] == 6'b111111), (tetris_FF[put_at_last+2] == 6'b111111), (tetris_FF[put_at_last+1] == 6'b111111), (tetris_FF[put_at_last] == 6'b111111)};

//---------------------------------------------------------------------
//    Output (3rd stage)
//---------------------------------------------------------------------

//always @(*) begin
//	if(!rst_n)	
//		score = 0;
//	else if(current_state == END_GAME || current_state == END_ROUND) begin
//		score = score_FF;
//	end
//	else
//		score = 0;
//end

always @(*) begin
	if(!rst_n)	
		score = 0;
	else if(current_state == END_GAME) begin
		score = score_FF;
	end
	else if(current_state == PLACE_TETRO) begin
		if(fail_signal || input_cntr == 15) begin//delay to endgame
			score = 0;
		end
		else begin
			case(clear_state)
				4'b0001: begin
					score = score_FF+1;
				end
				4'b0010: begin
					score = score_FF+1;
				end
				4'b0011: begin
					score = score_FF+2;
				end
				4'b0100: begin
					score = score_FF+1;
				end
				4'b0101: begin
					score = score_FF+2;
				end
				4'b0110: begin
					score = score_FF+2;
				end
				4'b0111: begin
					score = score_FF+3;
				end
				4'b1000: begin
					score = score_FF+1;
				end
				4'b1001: begin
					score = score_FF+2;
				end
				4'b1010: begin
					score = score_FF+2;
				end
				4'b1011: begin
					score = score_FF+3;
				end
				4'b1100: begin
					score = score_FF+2;
				end
				4'b1101: begin
					score = score_FF+3;
				end
				4'b1110: begin
					score = score_FF+3;
				end
				4'b1111: begin
					score = score_FF+4;
				end
				default: score = score_FF;
			endcase
		end
	end
	else
		score = 0;
end

//always @(posedge clk or negedge rst_n) begin
//	if(!rst_n)	
//		fail <= 0;
//	else begin
//		case(current_state)
//			CHECK_FAIL: begin
//				fail <= fail_signal;
//			end
//			default: fail <= 0;
//		endcase
//	end
//end

always @(*) begin
	if(!rst_n)	
		fail = 0;
	else if(current_state == END_GAME) begin
		fail = fail_signal;
	end
	else 
		fail = 0;
end

always @(*) begin
	if(!rst_n)	
		tetris = 0;
	else if(current_state == END_GAME) begin
		tetris[6*0+5:6*0] = (tetris_FF[0]);
		tetris[6*1+5:6*1] = (tetris_FF[1]);
		tetris[6*2+5:6*2] = (tetris_FF[2]);
		tetris[6*3+5:6*3] = (tetris_FF[3]);
		tetris[6*4+5:6*4] = (tetris_FF[4]);
		tetris[6*5+5:6*5] = (tetris_FF[5]);
		tetris[6*6+5:6*6] = (tetris_FF[6]);
		tetris[6*7+5:6*7] = (tetris_FF[7]);
		tetris[6*8+5:6*8] = (tetris_FF[8]);
		tetris[6*9+5:6*9] = (tetris_FF[9]);
		tetris[6*10+5:6*10] = (tetris_FF[10]);
		tetris[6*11+5:6*11] = (tetris_FF[11]);
	end
	else
		tetris = 0;
end

//always @(posedge clk or negedge rst_n) begin
//	if(!rst_n) begin
//		score_valid <= 0;
//		tetris_valid <= 0;
//	end
//	else begin
//		case(current_state)
//			CHECK_FAIL: begin
//				if(fail_signal || input_cntr == 15) begin
//					score_valid <= 1;
//					tetris_valid <= 1;
//				end
//				else begin
//					score_valid <= 1;
//					tetris_valid <= 0;
//				end
//			end
//			default: begin
//				score_valid <= 0;
//				tetris_valid <= 0;
//			end
//		endcase
//	end
//end

always @(*) begin
	if(!rst_n) begin
		score_valid = 0;
	end
	else begin
		case(current_state)
			PLACE_TETRO: begin
				score_valid = (fail_signal || input_cntr == 15) ? 0 : 1;
			end
			END_GAME: begin
				score_valid = 1;
			end
			default: begin
				score_valid = 0;
			end
		endcase
	end
end

always @(*) begin
	if(!rst_n)	
		tetris_valid = 0;
	else begin
		case(current_state)
			END_GAME: begin
				tetris_valid = score_valid;
			end
			default:
				tetris_valid = 0;
		endcase
	end
end

//---------------------------------------------------------------------
//    Functions
//---------------------------------------------------------------------

function [3:0] findHighestColumn;
	input [11:0] t;
begin

//always @(*) begin
	//if(t[11]) begin
	//	findHighestColumn = 4'd12;
	//end
	//else if(t[10]) begin
	//	findHighestColumn = 4'd11;
	//end
	//else if(t[9]) begin
	//	findHighestColumn = 4'd10;
	//end
	//else if(t[8]) begin
	//	findHighestColumn = 4'd9;
	//end
	//else if(t[7]) begin
	//	findHighestColumn = 4'd8;
	//end
	//else if(t[6]) begin
	//	findHighestColumn = 4'd7;
	//end
	//else if(t[5]) begin
	//	findHighestColumn = 4'd6;
	//end
	//else if(t[4]) begin
	//	findHighestColumn = 4'd5;
	//end
	//else if(t[3]) begin
	//	findHighestColumn = 4'd4;
	//end
	//else if(t[2]) begin
	//	findHighestColumn = 4'd3;
	//end
	//else if(t[1]) begin
	//	findHighestColumn = 4'd2;
	//end
	//else if(t[0]) begin
	//	findHighestColumn = 4'd1;
	//end
	//else 
	//	findHighestColumn = 4'd0;
    if (t[11] == 0) begin
        if (t[10] == 0) begin
            if (t[9] == 0) begin
                if (t[8] == 0) begin
                    if (t[7] == 0) begin
                        if (t[6] == 0) begin
                            if (t[5] == 0) begin
                                if (t[4] == 0) begin
                                    if (t[3] == 0) begin
                                        if (t[2] == 0) begin
                                            if (t[1] == 0) begin
                                                if (t[0] == 0)
                                                    findHighestColumn = 4'd0;  // No column found
                                                else
                                                    findHighestColumn = 4'd1;  // t[0] is the highest
                                            end
                                            else
                                                findHighestColumn = 4'd2;  // t[1] is the highest
                                        end
                                        else
                                            findHighestColumn = 4'd3;  // t[2] is the highest
                                    end
                                    else
                                        findHighestColumn = 4'd4;  // t[3] is the highest
                                end
                                else
                                    findHighestColumn = 4'd5;  // t[4] is the highest
                            end
                            else
                                findHighestColumn = 4'd6;  // t[5] is the highest
                        end
                        else
                            findHighestColumn = 4'd7;  // t[6] is the highest
                    end
                    else
                        findHighestColumn = 4'd8;  // t[7] is the highest
                end
                else
                    findHighestColumn = 4'd9;  // t[8] is the highest
            end
            else
                findHighestColumn = 4'd10;  // t[9] is the highest
        end
        else
            findHighestColumn = 4'd11;  // t[10] is the highest
    end
    else
        findHighestColumn = 4'd12;  // t[11] is the highest
//end

end
endfunction

function [3:0] Max_2_Bit;
	input [3:0] a;
	input [3:0] b;
begin
	Max_2_Bit = (a>b) ? a : b;	
end

endfunction

function [3:0] Max_3_Bit;
	input [3:0] a;
	input [3:0] b;
	input [3:0] c;

reg [3:0] tmp;
begin
	tmp = (a>b) ? a : b;
	Max_3_Bit = (tmp>c) ? tmp : c;
end

endfunction

function [3:0] Max_4_Bit;
	input [3:0] a;
	input [3:0] b;
	input [3:0] c;
	input [3:0] d;

reg [3:0] tmp [0:1];
begin
	tmp[0] = (a>b) ? a : b;	
	tmp[1] = (c>d) ? c : d;
	Max_4_Bit = (tmp[0]>tmp[1]) ? tmp[0] : tmp[1];
end
endfunction

endmodule


//module Max_2_Bit(
//	input [3:0] a,
//	input [3:0] b,
//	output reg [3:0] A
//);
//
//always @(*) begin
//	A = (a>b) ? a : b;	
//end
//
//endmodule



//module Max_3_Bit(
//	input [3:0] a,
//	input [3:0] b,
//	input [3:0] c,
//	output reg [3:0] A
//);
//
//reg [3:0] tmp;
//
//always @(*) begin
//	tmp = (a>b) ? a : b;
//	A = (tmp>c) ? tmp : c;
//end
//
//endmodule


//module Max_4_Bit(
//	input [3:0] a,
//	input [3:0] b,
//	input [3:0] c,
//	input [3:0] d,
//	output reg [3:0] A
//);
//
//reg [3:0] tmp [0:1];
//
//always @(*) begin
//	tmp[0] = (a>b) ? a : b;	
//	tmp[1] = (c>d) ? c : d;
//	A = (tmp[0]>tmp[1]) ? tmp[0] : tmp[1];
//end
//
//endmodule