module imem(clk, addr, rdata);
	input clk;
	input [31:0] addr;
	output reg [31:0] rdata;

	reg [31:0] rom [0:255];

	initial $readmemh("fib.hex", rom);

	always @(posedge clk)
		rdata <= rom[addr[9:2]];
endmodule
