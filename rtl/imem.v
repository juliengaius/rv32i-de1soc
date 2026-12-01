module imem(clk, addr, rdata);
	parameter FIB_FILE  = "fib_loop.hex";
	parameter ALU_FILE  = "alu_explorer.hex";
	parameter SORT_FILE = "sort.hex";
	input clk;
	input [31:0] addr;
	output reg [31:0] rdata;

	reg [31:0] rom [0:255];

	integer i;
	initial begin
		for (i = 0; i < 256; i = i + 1)
			rom[i] = 32'h00000013;           
		$readmemh(FIB_FILE,  rom, 0);        
		$readmemh(ALU_FILE,  rom, 64);       
		$readmemh(SORT_FILE, rom, 128);      
	end

	always @(posedge clk)
		rdata <= rom[addr[9:2]];
endmodule
