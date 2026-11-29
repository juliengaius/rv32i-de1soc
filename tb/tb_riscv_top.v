`timescale 1ns/1ps
// Full-board simulation (run from quartus/, where imem finds fib.hex): runs fib.hex through riscv_top in run mode (SW9 = 1),
// then single-steps once in step mode, and checks every Fibonacci register via the
// debug port (SW[4:0] -> dbg_data), exactly what the HEX displays will show.
module tb_riscv_top;
	reg CLOCK_50;
	reg [3:0] KEY;
	reg [9:0] SW;
	wire [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
	wire [9:0] LEDR;
	integer errors, k;
	reg [31:0] fib [0:16];

	riscv_top dut(.CLOCK_50(CLOCK_50), .KEY(KEY), .SW(SW), .HEX0(HEX0), .HEX1(HEX1), .HEX2(HEX2),
		.HEX3(HEX3), .HEX4(HEX4), .HEX5(HEX5), .LEDR(LEDR));
	defparam dut.sc.RUN_MAX = 4;     // fast run mode for simulation only

	initial CLOCK_50 = 0;
	always #10 CLOCK_50 = ~CLOCK_50;   // 50 MHz

	initial begin
		errors = 0;
		fib[0] = 0;
		fib[1] = 0; fib[2] = 1;
		for (k = 3; k <= 15; k = k + 1) fib[k] = fib[k-1] + fib[k-2];
		fib[16] = 377;

		// ---- step mode: reset, then one KEY1 press must move the FSM exactly one state ----
		SW = 10'd0; KEY = 4'b1110;            // KEY0 pressed = reset
		repeat (5) @(posedge CLOCK_50);
		KEY = 4'b1111;
		repeat (10) @(posedge CLOCK_50);
		if (LEDR[9:7] !== 3'd0) begin $display("FAIL state after reset = %0d", LEDR[9:7]); errors = errors + 1; end
		KEY[1] = 0; repeat (20) @(posedge CLOCK_50); KEY[1] = 1;   // hold the key for 20 cycles
		repeat (10) @(posedge CLOCK_50);
		if (LEDR[9:7] !== 3'd1) begin $display("FAIL one press -> state %0d, expected 1", LEDR[9:7]); errors = errors + 1; end
		else $display("PASS one KEY1 press = exactly one step");

		// ---- run mode: let the whole program run ----
		SW[9] = 1;
		repeat (2000) @(posedge CLOCK_50);
		SW[9] = 0;
		if (LEDR[6:0] !== 7'd17) begin $display("FAIL PC index = %0d, expected 17 (ebreak)", LEDR[6:0]); errors = errors + 1; end
		else $display("PASS halted on ebreak (PC = 68)");
		if (LEDR[9:7] !== 3'd7) begin $display("FAIL state LEDs = %0d, expected 7 (HALT)", LEDR[9:7]); errors = errors + 1; end
		else $display("PASS state LEDs frozen at 111 (HALT)");

		for (k = 1; k <= 16; k = k + 1) begin
			SW[4:0] = k;
			#1;
			if (dut.dbg_data !== fib[k]) begin
				$display("FAIL x%0d = %0d, expected %0d", k, dut.dbg_data, fib[k]); errors = errors + 1;
			end
			else $display("PASS x%0d = %0d (HEX shows %h)", k, dut.dbg_data, dut.dbg_data[23:0]);
		end
		$display("Done: %0d errors", errors);
		$stop;
	end
endmodule
