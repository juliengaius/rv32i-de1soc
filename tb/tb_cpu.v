`timescale 1ns/1ps
// CPU testbench: simulated instruction ROM + data RAM (1-cycle synchronous read,
// same as DE1-SoC block RAM). Runs fib.hex (the same file the board uses), then
// checks every Fibonacci register, the stored word, and the halt.
module tb_cpu;
	reg clk, reset, en;
	wire [31:0] pc, dmem_addr, dmem_wdata, dbg_data;
	wire dmem_we;
	wire [2:0] state;
	wire halted;
	reg [31:0] imem_rdata, dmem_rdata;
	reg [4:0] dbg_sel;
	integer errors, cycles, k;
	reg [31:0] fib [0:16];

	cpu dut(.clk(clk), .reset(reset), .en(en), .reset_pc(32'd0), .imem_rdata(imem_rdata), .dmem_rdata(dmem_rdata),
		.pc(pc), .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata), .dmem_we(dmem_we),
		.dbg_sel(dbg_sel), .dbg_data(dbg_data), .state(state), .halted(halted));

	// ---- memories (256 words each, word-addressed with addr[9:2]) ----
	reg [31:0] rom [0:255];
	reg [31:0] ram [0:255];

	always @(posedge clk) imem_rdata <= rom[pc[9:2]];
	always @(posedge clk) begin
		if (dmem_we) ram[dmem_addr[9:2]] <= dmem_wdata;
		dmem_rdata <= ram[dmem_addr[9:2]];
	end

	initial clk = 0;
	always #5 clk = ~clk;

	initial begin
		errors = 0;
		en = 1;          // core steps every cycle (on the board, step_ctrl drives this)
		dbg_sel = 0;
		for (k = 0; k < 256; k = k + 1) begin rom[k] = 32'h00000013; ram[k] = 32'd0; end  // nop fill
		$readmemh("programs/test/fib.hex", rom);

		// expected: x1 = F0 = 0, x2 = F1 = 1, x3 = F2 = 1, ... x15 = F14 = 377, x16 = 377 (loaded back)
		fib[0] = 0; fib[1] = 0; fib[2] = 1;
		for (k = 3; k <= 15; k = k + 1) fib[k] = fib[k-1] + fib[k-2];
		fib[16] = 377;

		reset = 1;
		@(posedge clk); @(posedge clk);
		reset = 0;

		// run until the CPU enters HALT (on ebreak at address 68), or time out
		cycles = 0;
		while (!halted && cycles < 500) begin
			@(posedge clk);
			cycles = cycles + 1;
		end
		repeat (10) @(posedge clk);   // sit on ebreak to prove the PC stays put
		$display("Reached halt after %0d cycles, PC = %0d", cycles, pc);

		// read every register through the debug port, the same way the HEX displays will
		for (k = 1; k <= 16; k = k + 1) begin
			dbg_sel = k;
			#1;
			if (dbg_data !== fib[k]) begin
				$display("FAIL x%0d = %0d, expected %0d", k, dbg_data, fib[k]);
				errors = errors + 1;
			end
			else
				$display("PASS x%0d = %0d", k, dbg_data);
		end
		dbg_sel = 0; #1;
		if (dbg_data !== 32'd0) begin $display("FAIL x0 through debug port = %0d", dbg_data); errors = errors + 1; end
		if (ram[0] !== 32'd377) begin $display("FAIL memory[0] = %0d, expected 377", ram[0]); errors = errors + 1; end
		else $display("PASS memory[0] = 377");
		if (pc !== 32'd68) begin $display("FAIL PC moved past halt: %0d", pc); errors = errors + 1; end
		else $display("PASS PC held at 68 (halt)");
		if (halted !== 1'b1 || state !== 3'd7) begin $display("FAIL not in HALT: state = %0d", state); errors = errors + 1; end
		else $display("PASS FSM frozen in HALT (state 7)");

		$display("Done: %0d errors", errors);
		$stop;
	end
endmodule
