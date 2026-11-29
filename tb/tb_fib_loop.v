`timescale 1ns/1ps
// Program test: fib_loop (loop Fibonacci, 24 terms written to display RAM).
// The testbench stands in for the MMIO side: writes at 0x800-0x8FF go to a
// model of display RAM (disp[]), not to data RAM, as the contract requires.
module tb_fib_loop;
	reg clk, reset, en;
	reg [31:0] reset_pc;
	wire [31:0] pc, dmem_addr, dmem_wdata, dbg_data;
	wire dmem_we;
	wire [2:0] state;
	wire halted;
	reg [31:0] imem_rdata, dmem_rdata;
	reg [4:0] dbg_sel;
	integer errors, cycles, k;
	reg [31:0] a, b, t;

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
		$readmemh("programs/fib_loop.hex", rom);

		reset_pc = 32'h000;
		reset = 1; @(posedge clk); @(posedge clk); #1 reset = 0;
		cycles = 0;
		while (!halted && cycles < 5000) begin @(posedge clk); cycles = cycles + 1; end
		repeat (5) @(posedge clk);

		$display("Halted at PC = %0d after %0d cycles (%0d display writes)", pc, cycles, disp_writes);
		if (!halted) begin $display("FAIL never halted"); errors = errors + 1; end
		if (pc !== 32'd48) begin $display("FAIL PC = %0d, expected 48 (ebreak)", pc); errors = errors + 1; end
		if (disp_writes !== 24) begin $display("FAIL %0d display writes, expected 24", disp_writes); errors = errors + 1; end

		// expected screen: 1, 1, 2, 3, 5, ... (24 terms)
		a = 0; b = 1;
		for (k = 0; k < 24; k = k + 1) begin
			if (disp[k] !== b) begin
				$display("FAIL display word %0d (0x%h) = %0d, expected %0d", k, 32'h800 + 4*k, disp[k], b);
				errors = errors + 1;
			end
			else $display("PASS display word %0d (0x%h) = %0d", k, 32'h800 + 4*k, disp[k]);
			t = a + b; a = b; b = t;
		end
		if (disp[24] !== 32'hDEADBEEF) begin $display("FAIL wrote past word 23"); errors = errors + 1; end

		dbg_sel = 5; #1;
		if (dbg_data !== 0) begin $display("FAIL x5 = %0d, expected 0", dbg_data); errors = errors + 1; end
		else $display("PASS loop counter x5 = 0");

		$display("Done: %0d errors", errors);
		$stop;
	end
endmodule
