`timescale 1ns/1ps
module tb_display;
	reg CLOCK_50;
	reg [3:0] KEY;
	reg [9:0] SW;
	wire [9:0] LEDR;
	wire [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
	wire [8:0] vx, vcolor;
	wire [7:0] vy;
	wire vw;
	integer f, i, errors;

	riscv_system #(.RUN_MAX(50)) dut(.CLOCK_50(CLOCK_50), .KEY(KEY), .SW(SW), .LEDR(LEDR),
		.HEX0(HEX0), .HEX1(HEX1), .HEX2(HEX2), .HEX3(HEX3), .HEX4(HEX4), .HEX5(HEX5),
		.vga_x(vx), .vga_y(vy), .vga_color(vcolor), .vga_write(vw));

	reg [8:0] fb [0:76799];

	initial CLOCK_50 = 0;
	always #10 CLOCK_50 = ~CLOCK_50;

	always @(posedge CLOCK_50)
		if (vw && vx < 320 && vy < 240) fb[vy * 320 + vx] <= vcolor;

	task press;
		input integer k;
		begin
			KEY[k] = 1'b0; repeat (6) @(posedge CLOCK_50);
			KEY[k] = 1'b1; repeat (6) @(posedge CLOCK_50);
		end
	endtask

	task reset_sys;
		begin
			KEY[0] = 1'b0; repeat (80) @(posedge CLOCK_50);   // held long enough to clear display RAM (64 clocks)
			KEY[0] = 1'b1; repeat (4) @(posedge CLOCK_50);
		end
	endtask

	task snap;
		input [8*40-1:0] name;
		begin
			repeat (2 * 76800 + 10) @(posedge CLOCK_50);
			f = $fopen(name, "w");
			for (i = 0; i < 76800; i = i + 1) $fwrite(f, "%03x\n", fb[i]);
			$fclose(f);
			$display("wrote %0s  pc=%h state=%0d halted=%b", name, dut.pc, dut.state, dut.halted);
		end
	endtask

	initial begin
		errors = 0;
		for (i = 0; i < 32; i = i + 1) dut.core.dp.rff.regs[i] = 32'd0;
		for (i = 0; i < 256; i = i + 1) dut.dm.ram[i] = 32'd0;
		KEY = 4'b1111;
		SW = 10'd0;

		SW[8:7] = 2'b00; SW[6] = 1'b0; reset_sys;
		repeat (37) press(1);
		snap("frame_fib_cpu_step.txt");

		SW[6] = 1'b1;
		repeat (2000) @(posedge CLOCK_50);
		snap("frame_fib_cpu_done.txt");
		press(3);
		snap("frame_fib_prog.txt");
		if (dut.dr.mem[0] !== 32'd1 || dut.dr.mem[23] !== 32'h0000B520) begin $display("FAIL fib display words"); errors = errors + 1; end
		else $display("PASS fib: word 0 = 1, word 23 = B520");
		if (dut.dm.ram[0] !== 32'd0) begin $display("FAIL display write leaked into RAM word 0"); errors = errors + 1; end
		else $display("PASS mmio: writes to 0x800 did not touch RAM");

		SW[8:7] = 2'b01; SW[5:3] = 3'd2; SW[2:0] = 3'd6; reset_sys;
		press(2);
		repeat (3000) @(posedge CLOCK_50);
		snap("frame_alu_cpu.txt");
		press(3);
		snap("frame_alu_prog.txt");
		if ({dut.dr.mem[0], dut.dr.mem[1], dut.dr.mem[2], dut.dr.mem[3]} !== {32'd2, 32'd6, 32'd1, 32'hFFFFFFFC}) begin
			$display("FAIL alu explorer words %h %h %h %h", dut.dr.mem[0], dut.dr.mem[1], dut.dr.mem[2], dut.dr.mem[3]); errors = errors + 1;
		end
		else $display("PASS alu explorer: 2 - 6 = FFFFFFFC via switches and KEY2");

		SW[8:7] = 2'b10;
		dut.im.rom[129] = 32'h00200713;   // shorten the sort's on-screen pause for simulation (addi x14, x0, 2)
		reset_sys;
		repeat (20000) @(posedge CLOCK_50);
		snap("frame_sort_cpu.txt");
		press(3);
		snap("frame_sort_prog.txt");
		if ({dut.dr.mem[6], dut.dr.mem[7], dut.dr.mem[8], dut.dr.mem[9], dut.dr.mem[10], dut.dr.mem[11]} !==
		    {32'd3, 32'd7, 32'd11, 32'd19, 32'd25, 32'd42}) begin $display("FAIL sort after words"); errors = errors + 1; end
		else $display("PASS sort: after = 3 7 11 19 25 42");
		if (dut.dm.ram[0] !== 32'd3) begin $display("FAIL sort RAM array"); errors = errors + 1; end
		else $display("PASS sort: array sorted in RAM, display writes kept out of RAM");
		$display("Done: %0d errors", errors);
		$finish;
	end
endmodule
