module branch_cmp(a, b, funct3, taken);
	input [31:0] a, b;
	input [2:0] funct3;
	output reg taken;

	localparam BEQ  = 3'b000;
	localparam BNE  = 3'b001;
	localparam BLT  = 3'b100;
	localparam BGE  = 3'b101;
	localparam BLTU = 3'b110;
	localparam BGEU = 3'b111;

	always @(*) begin
		case (funct3)
			BEQ:  taken = (a == b);
			BNE:  taken = (a != b);
			BLT:  taken = ($signed(a) < $signed(b));
			BGE:  taken = ($signed(a) >= $signed(b));
			BLTU: taken = (a < b);
			BGEU: taken = (a >= b);
			default: taken = 1'b0;
		endcase
	end
endmodule
