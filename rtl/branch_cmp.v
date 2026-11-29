module branch_cmp (a, b, funct3, taken);
	input [31:0] a, b;
	input [2:0] funct3;
	output reg taken;
	
	localparam BEQ = 3'b000;	//a==b
	localparam BNE = 3'b001;	//a!=b
	localparam BLT = 3'b100;	//a < b (signed)
	localparam BGE = 3'b101;	//a >= b (signed)
	localparam BLTU = 3'b110;	//a < b (unsigned)(address/size comparator)
	localparam BGEU = 3'b111;  //a >= b (unsigned)
	
	always @(*) begin
		case (funct3)
			BEQ: taken = (a == b);
			BNE: taken = (a != b);
			BLT: taken = ($signed(a) < $signed(b));
			BGE: taken = ($signed(a) >= $signed(b));
			BLTU: taken = (a < b);
			BGEU: taken = (a >= b);
			default: taken = 1'b0;
		endcase
	end
endmodule
	