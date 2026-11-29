`timescale 1ns/1ps
// Program test: sort (bubble sort of 6 numbers). Words 0-5 = before; words 6-11 = the array,
// refreshed at the start and after every pass. The real pause between pictures is ~38M cycles,
// too long to simulate, so after loading the program the testbench shortens that one constant
// (addi x14, x0, 22 -> 2); every other instruction is exactly what runs on the board.
// The testbench stands in for the MMIO side: writes at 0x800-0x8FF go to a
// model of display RAM (disp[]), not to data RAM, as the contract requires.
module tb_sort;
	reg clk, reset, en;
	reg [31:0] reset_pc;
	wire [31:0] pc, dmem_addr, dmem_wdata, dbg_data;
	wire dmem_we;
	wire [2:0] state;
	wire halted;
	reg [31:0] imem_rdata, dmem_rdata;
	reg [4:0] dbg_sel;
	integer errors, cycles, k;
	reg [31:0] expect_w [0:11];
	reg [191:0] expect_snap [0:5];     // the progress row after each picture: start, then passes 1-5
	reg [191:0] snap [0:7];
	integer nsnap;
	initial begin
		expect_w[0]=42; expect_w[1]=7;  expect_w[2]=19; expect_w[3]=3;  expect_w[4]=25; expect_w[5]=11;
		expect_w[6]=3;  expect_w[7]=7;  expect_w[8]=11; expect_w[9]=19; expect_w[10]=25; expect_w[11]=42;
		expect_snap[0] = {32'd42, 32'd7,  32'd19, 32'd3,  32'd25, 32'd11};
		expect_snap[1] = {32'd7,  32'd19, 32'd3,  32'd25, 32'd11, 32'd42};
		expect_snap[2] = {32'd7,  32'd3,  32'd19, 32'd11, 32'd25, 32'd42};
		expect_snap[3] = {32'd3,  32'd7,  32'd11, 32'd19, 32'd25, 32'd42};
		expect_snap[4] = {32'd3,  32'd7,  32'd11, 32'd19, 32'd25, 32'd42};
		expect_snap[5] = {32'd3,  32'd7,  32'd11, 32'd19, 32'd25, 32'd42};
		nsnap = 0;
	end

	cpu dut(.clk(clk), .reset(reset), .en(en), .reset_pc(reset_pc),
		.imem_rdata(imem_rdata), .dmem_rdata(dmem_rdata),
		.pc(pc), .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata), .dmem_we(dmem_we),
		.dbg_sel(dbg_sel), .dbg_data(dbg_data), .state(state), .halted(halted));

	reg [31:0] rom  [0:255];
	reg [31:0] ram  [0:255];
	reg [31:0] disp [0:63];       // display RAM model, 0x800-0x8FF
	integer disp_writes;

	always @(posedge clk) imem_rdata <= rom[pc[9:2]];
	always @(posedge clk) begin
		if (dmem_we) begin
			if (dmem_addr >= 32'h800 && dmem_addr <= 32'h8FF) begin
				disp[dmem_addr[7:2]] <= dmem_wdata;
				disp_writes = disp_writes + 1;
				if (dmem_addr[7:2] == 6'd11 && nsnap < 8) begin   // the last word of a progress picture
					snap[nsnap] = {disp[6], disp[7], disp[8], disp[9], disp[10], dmem_wdata};
					nsnap = nsnap + 1;
				end
			end
			else if (dmem_addr < 32'h400) ram[dmem_addr[9:2]] <= dmem_wdata;
			else begin $display("FAIL write to unmapped address 0x%h", dmem_addr); errors = errors + 1; end
		end
		dmem_rdata <= ram[dmem_addr[9:2]];
	end

	initial clk = 0;
	always #5 clk = ~clk;

	initial begin
		errors = 0; en = 1; dbg_sel = 0; disp_writes = 0;
		for (k = 0; k < 256; k = k + 1) begin rom[k] = 32'h00000013; ram[k] = 0; end
		for (k = 0; k < 64; k = k + 1) disp[k] = 32'hDEADBEEF;   // marks "never written"
		$readmemh("programs/sort.hex", rom, 128);              // word 128 = address 0x200
		if (rom[129] !== 32'h01600713) begin $display("FAIL expected addi x14, x0, 22 at 0x204"); errors = errors + 1; end
		rom[129] = 32'h00200713;                                // addi x14, x0, 2: pause of 4 loop passes

		reset_pc = 32'h200;
		reset = 1; @(posedge clk); @(posedge clk); #1 reset = 0;
		cycles = 0;
		while (!halted && cycles < 20000) begin @(posedge clk); cycles = cycles + 1; end
		repeat (5) @(posedge clk);

		$display("Halted at PC = %0d after %0d cycles (%0d display writes)", pc, cycles, disp_writes);
		if (!halted) begin $display("FAIL never halted"); errors = errors + 1; end
		if (pc !== 32'd680) begin $display("FAIL PC = %0d, expected 680 (ebreak)", pc); errors = errors + 1; end
		if (disp_writes !== 42) begin $display("FAIL %0d display writes, expected 42 (12 at the start + 6 per pass)", disp_writes); errors = errors + 1; end
		if (nsnap !== 6) begin $display("FAIL %0d progress pictures, expected 6", nsnap); errors = errors + 1; end
		for (k = 0; k < 6 && k < nsnap; k = k + 1)
			if (snap[k] !== expect_snap[k]) begin
				$display("FAIL picture %0d: %0d %0d %0d %0d %0d %0d", k, snap[k][191:160], snap[k][159:128], snap[k][127:96], snap[k][95:64], snap[k][63:32], snap[k][31:0]);
				errors = errors + 1;
			end
			else $display("PASS picture %0d (%0s): %0d %0d %0d %0d %0d %0d", k, (k == 0) ? "start" : "after a pass", snap[k][191:160], snap[k][159:128], snap[k][127:96], snap[k][95:64], snap[k][63:32], snap[k][31:0]);
		for (k = 0; k < 12; k = k + 1) begin
			if (disp[k] !== expect_w[k]) begin
				$display("FAIL display word %0d = %0d, expected %0d", k, disp[k], expect_w[k]); errors = errors + 1;
			end
			else $display("PASS display word %0d = %0d %0s", k, disp[k], (k < 6) ? "(before)" : "(after)");
		end
		for (k = 0; k < 6; k = k + 1)
			if (ram[k] !== expect_w[k+6]) begin $display("FAIL ram[%0d] = %0d, not sorted in memory", k, ram[k]); errors = errors + 1; end
		if (disp[12] !== 32'hDEADBEEF) begin $display("FAIL wrote past word 11"); errors = errors + 1; end
		$display("Done: %0d errors", errors);
		$stop;
	end
endmodule
