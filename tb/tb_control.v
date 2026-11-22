`timescale 1ns/1ps
module tb_control;
	reg clk, reset;
	reg is_alu_reg, is_alu_imm, is_load, is_store;
	wire ir_we, ab_we, alu_src, aluout_we, mem_we, mdr_we, reg_we, wb_sel, pc_we;
	integer errors;

	control dut(.clk(clk), .reset(reset), .is_alu_reg(is_alu_reg), .is_alu_imm(is_alu_imm),
		.is_load(is_load), .is_store(is_store), .ir_we(ir_we), .ab_we(ab_we), .alu_src(alu_src),
		.aluout_we(aluout_we), .mem_we(mem_we), .mdr_we(mdr_we), .reg_we(reg_we),
		.wb_sel(wb_sel), .pc_we(pc_we));

	// all 9 control signals packed, in this order:
	// ir_we ab_we alu_src aluout_we mem_we mdr_we reg_we wb_sel pc_we
	wire [8:0] sigs = {ir_we, ab_we, alu_src, aluout_we, mem_we, mdr_we, reg_we, wb_sel, pc_we};

	// state numbers (must match the localparams in control.v)
	localparam FETCH = 3'd0, FETCH_WAIT = 3'd1, DECODE = 3'd2, EXECUTE = 3'd3,
	           MEM = 3'd4, MEM_WAIT = 3'd5, WRITEBACK = 3'd6;

	initial clk = 0;
	always #5 clk = ~clk;

	// check the current state and signals, then advance one clock
	task step;
		input [2:0] exp_state;
		input [8:0] exp_sigs;
		begin
			#1;
			if (dut.state !== exp_state || sigs !== exp_sigs) begin
				$display("FAIL state=%0d (exp %0d) sigs=%b (exp %b)", dut.state, exp_state, sigs, exp_sigs);
				errors = errors + 1;
			end
			else
				$display("PASS state=%0d sigs=%b", dut.state, sigs);
			@(posedge clk);
		end
	endtask

	task set_type;
		input r, i, l, s;
		begin
			is_alu_reg = r; is_alu_imm = i; is_load = l; is_store = s;
		end
	endtask

	initial begin
		errors = 0;
		set_type(0, 0, 0, 0);
		reset = 1;
		@(posedge clk); @(posedge clk);
		reset = 0;

		$display("--- add (R-type ALU) ---");
		set_type(1, 0, 0, 0);
		step(FETCH,      9'b000000000);
		step(FETCH_WAIT, 9'b100000000);   // ir_we
		step(DECODE,     9'b010000000);   // ab_we
		step(EXECUTE,    9'b000100000);   // aluout_we, alu_src = 0 (register)
		step(WRITEBACK,  9'b000000101);   // reg_we, pc_we, wb_sel = 0 (ALUOut)

		$display("--- addi (I-type ALU) ---");
		set_type(0, 1, 0, 0);
		step(FETCH,      9'b000000000);
		step(FETCH_WAIT, 9'b100000000);
		step(DECODE,     9'b010000000);
		step(EXECUTE,    9'b001100000);   // alu_src = 1 (immediate)
		step(WRITEBACK,  9'b000000101);

		$display("--- lw (load) ---");
		set_type(0, 0, 1, 0);
		step(FETCH,      9'b000000000);
		step(FETCH_WAIT, 9'b100000000);
		step(DECODE,     9'b010000000);
		step(EXECUTE,    9'b001100000);   // address = rs1 + imm
		step(MEM,        9'b000000000);   // address to RAM, no write
		step(MEM_WAIT,   9'b000001000);   // mdr_we
		step(WRITEBACK,  9'b000000111);   // reg_we, wb_sel = 1 (MDR), pc_we

		$display("--- sw (store) ---");
		set_type(0, 0, 0, 1);
		step(FETCH,      9'b000000000);
		step(FETCH_WAIT, 9'b100000000);
		step(DECODE,     9'b010000000);
		step(EXECUTE,    9'b001100000);   // address = rs1 + imm
		step(MEM,        9'b000010001);   // mem_we, pc_we; no writeback

		$display("--- unsupported (e.g. a branch): skipped ---");
		set_type(0, 0, 0, 0);
		step(FETCH,      9'b000000000);
		step(FETCH_WAIT, 9'b100000000);
		step(DECODE,     9'b010000000);
		step(EXECUTE,    9'b001100000);   // goes straight back to FETCH

		$display("--- back to FETCH after skip ---");
		step(FETCH,      9'b000000000);

		$display("Done: %0d errors", errors);
		$stop;
	end
endmodule
