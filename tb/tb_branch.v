`timescale 1ns/1ps
// Branch/jump + program-select test for the CPU.
// Program 1 (address 0x000): loop Fibonacci with bne, all six branch types
//   (taken and not taken, signed and unsigned), and a jal/jalr call-and-return.
// Program 2 (address 0x080): a tiny program, run by setting reset_pc = 0x80.
module tb_branch;
	reg clk, reset, en;
	reg [31:0] reset_pc;
	wire [31:0] pc, dmem_addr, dmem_wdata, dbg_data;
	wire dmem_we;
	wire [2:0] state;
	wire halted;
	reg [31:0] imem_rdata, dmem_rdata;
	reg [4:0] dbg_sel;
	integer errors, cycles, k;

	cpu dut(.clk(clk), .reset(reset), .en(en), .reset_pc(reset_pc),
		.imem_rdata(imem_rdata), .dmem_rdata(dmem_rdata),
		.pc(pc), .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata), .dmem_we(dmem_we),
		.dbg_sel(dbg_sel), .dbg_data(dbg_data), .state(state), .halted(halted));

	reg [31:0] rom [0:255];
	reg [31:0] ram [0:255];
	always @(posedge clk) imem_rdata <= rom[pc[9:2]];
	always @(posedge clk) begin
		if (dmem_we) ram[dmem_addr[9:2]] <= dmem_wdata;
		dmem_rdata <= ram[dmem_addr[9:2]];
	end

	initial clk = 0;
	always #5 clk = ~clk;

	task check_reg;
		input [4:0] r;
		input [31:0] expected;
		begin
			dbg_sel = r; #1;
			if (dbg_data !== expected) begin
				$display("FAIL x%0d = %0d (0x%h), expected %0d", r, $signed(dbg_data), dbg_data, $signed(expected));
				errors = errors + 1;
			end
			else $display("PASS x%0d = %0d", r, $signed(dbg_data));
		end
	endtask

	task check_not;          // register must NOT hold this value (a skipped instruction)
		input [4:0] r;
		input [31:0] bad;
		begin
			dbg_sel = r; #1;
			if (dbg_data === bad) begin $display("FAIL x%0d = %0d: a skipped instruction ran", r, bad); errors = errors + 1; end
			else $display("PASS x%0d was skipped", r);
		end
	endtask

	task run_until;          // run until the CPU halts; it must halt on the ebreak at 'addr'
		input [31:0] addr;
		begin
			reset = 1; @(posedge clk); @(posedge clk); reset = 0;
			cycles = 0;
			while (!halted && cycles < 2000) begin @(posedge clk); cycles = cycles + 1; end
			repeat (10) @(posedge clk);
			$display("Halted at PC = %0d after %0d cycles", pc, cycles);
			if (pc !== addr) begin $display("FAIL PC = %0d, expected %0d", pc, addr); errors = errors + 1; end
			if (state !== 3'd7) begin $display("FAIL not frozen in HALT: state = %0d", state); errors = errors + 1; end
		end
	endtask

	initial begin
		errors = 0; en = 1; dbg_sel = 0;
		for (k = 0; k < 256; k = k + 1) begin rom[k] = 32'h00000013; ram[k] = 0; end
		$readmemh("programs/test/branch_test.hex", rom);            // program 1 at word 0
		$readmemh("programs/test/prog2.hex", rom, 32);              // program 2 at word 32 = address 0x80

		$display("=== program 1: reset_pc = 0x000 ===");
		reset_pc = 32'h000;
		run_until(32'd96);
		check_reg(2, 377);         // loop Fibonacci: 13 passes through bne
		check_reg(1, 233);
		check_reg(5, 0);           // loop counter ran down to 0
		check_reg(7, 377);         // sw then lw
		check_not(12, 99);         // blt -1 < 1 taken: skipped
		check_reg(13, 7);          // bltu not taken: executed
		check_not(14, 99);         // beq taken: skipped
		check_not(15, 99);         // bge taken: skipped
		check_reg(16, 5);          // bgeu not taken: executed
		check_reg(8, 92);          // jal wrote the return address
		check_reg(9, 42);          // the function ran
		check_reg(17, 1);          // jalr returned to the instruction after the call
		if (ram[0] !== 377) begin $display("FAIL memory[0] = %0d", ram[0]); errors = errors + 1; end
		else $display("PASS memory[0] = 377");

		$display("=== program 2: reset_pc = 0x080 ===");
		reset_pc = 32'h080;
		run_until(32'h088);
		check_reg(20, 123);
		check_reg(21, 124);

		$display("Done: %0d errors", errors);
		$stop;
	end
endmodule
