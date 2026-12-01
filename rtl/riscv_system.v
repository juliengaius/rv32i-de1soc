module riscv_system(CLOCK_50, KEY, SW, LEDR, HEX0, HEX1, HEX2, HEX3, HEX4, HEX5,
                    vga_x, vga_y, vga_color, vga_write);
	parameter RUN_MAX = 5000000;
	parameter FONT_FILE = "font.hex";
	parameter LIST_FILE = "listing.hex";
	parameter SCREEN_FILE = "screens.hex";

	input CLOCK_50;
	input [3:0] KEY;
	input [9:0] SW;
	output [9:0] LEDR;
	output [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
	output [8:0] vga_x;
	output [7:0] vga_y;
	output [8:0] vga_color;
	output vga_write;

	wire reset = ~KEY[0];
	wire en, dmem_we, ram_we, disp_we, taken, halted, view;
	wire [31:0] pc, imem_rdata, dmem_addr, dmem_wdata, dmem_rdata, ram_rdata, disp_rdata_a, disp_rdata_b;
	wire [31:0] dbg_data, ir, a, b, aluout, mdr, op_count;
	wire [4:0] dbg_sel;
	wire [5:0] disp_raddr;
	wire [2:0] state;
	reg [9:0] sw_meta, sw_s;

	always @(posedge CLOCK_50) begin
		sw_meta <= SW;
		sw_s <= sw_meta;
	end

	wire [1:0] mode = sw_s[6] ? 2'd2 : (sw_s[9] ? 2'd1 : 2'd0);

	step_ctrl #(.RUN_MAX(RUN_MAX)) sc(.clk(CLOCK_50), .reset(reset), .key_n(KEY[1]), .run(sw_s[9]), .fast(sw_s[6]), .en(en));
	op_counter opc(.clk(CLOCK_50), .reset(reset), .key_n(KEY[2]), .count(op_count));
	view_toggle vt(.clk(CLOCK_50), .reset(reset), .key_n(KEY[3]), .view(view));

	cpu core(.clk(CLOCK_50), .reset(reset), .en(en), .reset_pc({22'd0, sw_s[8:7], 8'd0}),
		.imem_rdata(imem_rdata), .dmem_rdata(dmem_rdata),
		.pc(pc), .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata), .dmem_we(dmem_we),
		.dbg_sel(dbg_sel), .dbg_data(dbg_data), .state(state),
		.ir(ir), .a(a), .b(b), .aluout(aluout), .mdr(mdr), .taken(taken), .halted(halted));

	imem im(.clk(CLOCK_50), .addr(pc), .rdata(imem_rdata));
	dmem dm(.clk(CLOCK_50), .we(ram_we), .addr(dmem_addr), .wdata(dmem_wdata), .rdata(ram_rdata));

	mmio io(.clk(CLOCK_50), .addr(dmem_addr), .we(dmem_we), .ram_rdata(ram_rdata), .disp_rdata(disp_rdata_a),
		.sw_a(sw_s[5:3]), .sw_b(sw_s[2:0]), .op_count(op_count), .ram_we(ram_we), .disp_we(disp_we), .rdata(dmem_rdata));

	disp_ram dr(.clk(CLOCK_50), .reset(reset), .we(disp_we), .waddr(dmem_addr[7:2]), .wdata(dmem_wdata),
		.raddr_a(dmem_addr[7:2]), .rdata_a(disp_rdata_a), .raddr_b(disp_raddr), .rdata_b(disp_rdata_b));

	display_ctrl #(.SCREEN_FILE(SCREEN_FILE), .FONT_FILE(FONT_FILE), .LIST_FILE(LIST_FILE)) dc(.clk(CLOCK_50), .reset(reset), .view(view), .mode(mode),
		.pc(pc), .ir(ir), .a(a), .b(b), .aluout(aluout), .mdr(mdr), .state(state), .taken(taken), .halted(halted),
		.dbg_sel(dbg_sel), .dbg_data(dbg_data), .disp_raddr(disp_raddr), .disp_rdata(disp_rdata_b),
		.vga_x(vga_x), .vga_y(vga_y), .vga_color(vga_color), .vga_write(vga_write));

	hex7seg h0(.hex(ir[3:0]),   .seg(HEX0));
	hex7seg h1(.hex(ir[7:4]),   .seg(HEX1));
	hex7seg h2(.hex(ir[11:8]),  .seg(HEX2));
	hex7seg h3(.hex(ir[15:12]), .seg(HEX3));
	hex7seg h4(.hex(ir[19:16]), .seg(HEX4));
	hex7seg h5(.hex(ir[23:20]), .seg(HEX5));

	assign LEDR[9:7] = state;
	assign LEDR[6:0] = pc[8:2];
endmodule
