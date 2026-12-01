module disp_ram(clk, reset, we, waddr, wdata, raddr_a, rdata_a, raddr_b, rdata_b);
	input clk, reset, we;
	input [5:0] waddr, raddr_a, raddr_b;
	input [31:0] wdata;
	output reg [31:0] rdata_a, rdata_b;

	reg [31:0] mem [0:63];
	reg [5:0] clr_addr;                      // sweeps 0..63 while reset is held

	integer i;
	initial begin                            // FPGA power-up values (block RAM and registers start at 0)
		for (i = 0; i < 64; i = i + 1) mem[i] = 32'd0;
		clr_addr = 6'd0;
	end

	always @(posedge clk) begin
		if (reset) begin
			mem[clr_addr] <= 32'd0;          // one word cleared per clock
			clr_addr <= clr_addr + 6'd1;
		end
		else if (we)
			mem[waddr] <= wdata;
		rdata_a <= mem[raddr_a];
		rdata_b <= mem[raddr_b];
	end
endmodule