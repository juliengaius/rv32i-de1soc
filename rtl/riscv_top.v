module riscv_top (CLOCK_50, KEY, SW, LEDR, HEX0, HEX1, HEX2, HEX3, HEX4, HEX5);

	input CLOCK_50;
	input [3:0] KEY;
	input [9:0] SW;
	output [9:0] LEDR;
	output [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;

	wire reset, en, dmem_we, taken, halted;
	wire [31:0] pc, imem_rdata, dmem_addr, dmem_wdata, dmem_rdata, dbg_data;
	wire [31:0] ir, a, b, aluout, mdr;
	wire [2:0] state;

	assign reset = ~KEY[0];

	step_ctrl sc(.clk(CLOCK_50), .reset(reset), .key_n(KEY[1]), .run(SW[9]), .en(en));
	cpu core(.clk(CLOCK_50), .reset(reset), .en(en), .reset_pc({22'd0, SW[8:7], 8'd0}),
		.imem_rdata(imem_rdata), .dmem_rdata(dmem_rdata),
		.pc(pc), .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata), .dmem_we(dmem_we),
		.dbg_sel(SW[4:0]), .dbg_data(dbg_data), .state(state),
		.ir(ir), .a(a), .b(b), .aluout(aluout), .mdr(mdr), .taken(taken), .halted(halted));
	imem im(.clk(CLOCK_50), .addr(pc), .rdata(imem_rdata));
	dmem dm(.clk(CLOCK_50), .we(dmem_we), .addr(dmem_addr), .wdata(dmem_wdata), .rdata(dmem_rdata));

	hex7seg h0(.hex(dbg_data[3:0]),   .seg(HEX0));
	hex7seg h1(.hex(dbg_data[7:4]),   .seg(HEX1));
	hex7seg h2(.hex(dbg_data[11:8]),  .seg(HEX2));
	hex7seg h3(.hex(dbg_data[15:12]), .seg(HEX3));
	hex7seg h4(.hex(dbg_data[19:16]), .seg(HEX4));
	hex7seg h5(.hex(dbg_data[23:20]), .seg(HEX5));

	assign LEDR[9:7] = state;
	assign LEDR[6:0] = pc[8:2];
endmodule
