module listing_rom(clk, addr, q);
	parameter INIT_FILE = "listing.hex";
	input clk;
	input [13:0] addr;
	output reg [7:0] q;

	reg [7:0] rom [0:16383];

	initial $readmemh(INIT_FILE, rom);

	always @(posedge clk)
		q <= rom[addr];
endmodule
