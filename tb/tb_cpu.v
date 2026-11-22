`timescale 1ns/1ps
// CPU testbench: simulated instruction ROM + data RAM (1-cycle synchronous read,
// same as DE1-SoC block RAM), runs a small program, then checks registers + memory.
module tb_cpu;
	reg clk, reset;
	wire [31:0] pc, dmem_addr, dmem_wdata;
	wire dmem_we;
	reg [31:0] imem_rdata, dmem_rdata;
	integer errors, cycles;

	cpu dut(.clk(clk), .reset(reset), .imem_rdata(imem_rdata), .dmem_rdata(dmem_rdata),
		.pc(pc), .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata), .dmem_we(dmem_we));

	// ---- memories (64 words each, word-addressed with addr[7:2]) ----
	reg [31:0] rom [0:63];
	reg [31:0] ram [0:63];

	always @(posedge clk) imem_rdata <= rom[pc[7:2]];
	always @(posedge clk) begin
		if (dmem_we) ram[dmem_addr[7:2]] <= dmem_wdata;
		dmem_rdata <= ram[dmem_addr[7:2]];
	end

	initial clk = 0;
	always #5 clk = ~clk;

	// ---- check one register ----
	task check_reg;
		input [4:0] r;
		input [31:0] expected;
		begin
			if (dut.dp.rff.regs[r] !== expected) begin
				$display("FAIL x%0d = %0d (0x%h), expected %0d", r, $signed(dut.dp.rff.regs[r]), dut.dp.rff.regs[r], $signed(expected));
				errors = errors + 1;
			end
			else
				$display("PASS x%0d = %0d", r, $signed(dut.dp.rff.regs[r]));
		end
	endtask

	integer k;
	initial begin
		errors = 0;
		for (k = 0; k < 64; k = k + 1) begin rom[k] = 32'h00000013; ram[k] = 32'd0; end  // fill with nop

		// ---- program (hand-encoded) ----
		rom[0] = 32'h00500093;   // addi x1, x0, 5      x1 = 5
		rom[1] = 32'h00700113;   // addi x2, x0, 7      x2 = 7
		rom[2] = 32'h002081b3;   // add  x3, x1, x2     x3 = 12
		rom[3] = 32'h40110233;   // sub  x4, x2, x1     x4 = 2
		rom[4] = 32'h00302423;   // sw   x3, 8(x0)      mem[8] = 12
		rom[5] = 32'h00802283;   // lw   x5, 8(x0)      x5 = 12
		rom[6] = 32'hfff28313;   // addi x6, x5, -1     x6 = 11
		rom[7] = 32'h001223b3;   // slt  x7, x4, x1     x7 = (2 < 5) = 1
		rom[8] = 32'h00100073;   // ebreak -> unsupported, PC never advances (halt)

		reset = 1;
		@(posedge clk); @(posedge clk);
		reset = 0;

		// run until the PC reaches the halt instruction (or time out)
		cycles = 0;
		while (pc != 32'd32 && cycles < 200) begin
			@(posedge clk);
			cycles = cycles + 1;
		end
		repeat (10) @(posedge clk);   // sit on ebreak a bit to prove PC stays put

		$display("Reached halt after %0d cycles, PC = %0d", cycles, pc);
		check_reg(1, 32'd5);
		check_reg(2, 32'd7);
		check_reg(3, 32'd12);
		check_reg(4, 32'd2);
		check_reg(5, 32'd12);
		check_reg(6, 32'd11);
		check_reg(7, 32'd1);
		if (ram[2] !== 32'd12) begin $display("FAIL mem[8] = %0d, expected 12", ram[2]); errors = errors + 1; end
		else $display("PASS mem[8] = 12");
		if (pc !== 32'd32) begin $display("FAIL PC moved past halt: %0d", pc); errors = errors + 1; end
		else $display("PASS PC held at 32 (halt)");

		$display("Done: %0d errors", errors);
		$stop;
	end
endmodule
