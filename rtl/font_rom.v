module font_rom(clk, addr, q);
	parameter INIT_FILE = "font.hex";
	input clk;
	input [9:0] addr;
	output reg [7:0] q;

	reg [7:0] rom [0:1023];

	initial $readmemh(INIT_FILE, rom);

	always @(posedge clk)
		q <= rom[addr];
endmodule
