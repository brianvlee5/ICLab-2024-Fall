//############################################################################
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//    (C) Copyright System Integration and Silicon Implementation Laboratory
//    All Right Reserved
//		Date		: 2024/10
//		Version		: v1.0
//   	File Name   : HAMMING_IP.v
//   	Module Name : HAMMING_IP
//++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++
//############################################################################
module HAMMING_IP #(parameter IP_BIT = 8) (
    // Input signals
    IN_code,
    // Output signals
    OUT_code
);

// ===============================================================
// Input & Output
// ===============================================================
input [IP_BIT+4-1:0]  IN_code;

output reg [IP_BIT-1:0] OUT_code;

// ===============================================================
// Design
// ===============================================================
reg [3:0] syndrome;
reg [15:0] b [0:3];
reg [IP_BIT+4-1:0] masked [0:3];
reg [IP_BIT+4-1:0] in_correct;


always @(*) begin
    b[0] = 15'b101010101010101;
    b[1] = 15'b110011001100110;
    b[2] = 15'b111100001111000;
    b[3] = 15'b111111110000000;
    for(integer i=0; i<IP_BIT+4; i+=1) begin
        masked[0][i] = b[0][i] & IN_code[IP_BIT+3-i];
        masked[1][i] = b[1][i] & IN_code[IP_BIT+3-i];
        masked[2][i] = b[2][i] & IN_code[IP_BIT+3-i];
        masked[3][i] = b[3][i] & IN_code[IP_BIT+3-i];
    end
    syndrome[0] = ^masked[0];
    syndrome[1] = ^masked[1];
    syndrome[2] = ^masked[2];
    syndrome[3] = ^masked[3];

    if(syndrome == 0)
        for(integer i=0; i<IP_BIT+4; i+=1) begin
            in_correct[i] = IN_code[i];
        end
    else begin
        for(integer i=0; i<IP_BIT+4; i+=1) begin
            if(i == IP_BIT+4-syndrome)
                in_correct[i] = ~IN_code[i];
            else
                in_correct[i] = IN_code[i];
        end
    end

    OUT_code = {in_correct[IP_BIT+1], in_correct[IP_BIT-1:IP_BIT-3], in_correct[IP_BIT-5:0]};

end


endmodule