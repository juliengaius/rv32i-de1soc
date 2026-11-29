`timescale 1ns/1ps
module tb_control;
	reg clk, reset;
	reg en;   // clock enable: held at 1 here, so the FSM steps every cycle
	reg is_alu_reg, is_alu_imm, is_load, is_store;
	reg is_branch, is_jal, is_jalr, taken, is_ebreak;
	wire [1:0] pc_src, wb_src;
	wire ir_we, ab_we, alu_src, aluout_we, mem_we, mdr_we, reg_we, pc_we;
	integer errors;

	control dut(.clk(clk), .reset(reset), .en(en), .state(), .is_ebreak(is_ebreak), .is_alu_reg(is_alu_reg), .is_alu_imm(is_alu_imm),
		.is_load(is_load), .is_store(is_store), .ir_we(ir_we), .ab_we(ab_we), .alu_src(alu_src),
		.aluout_we(aluout_we), .mem_we(mem_we), .mdr_we(mdr_we), .reg_we(reg_we),
		.pc_src(pc_src), .wb_src(wb_src), .pc_we(pc_we),
		.is_branch(is_branch), .is_jal(is_jal), .is_jalr(is_jalr), .taken(taken));

	// all 9 control signals packed, in this order:
	// ir_we ab_we alu_src aluout_we mem_we mdr_we reg_we wb_src[0] pc_we
	// (wb_src[0] is the old wb_sel: 1 = MDR). pc_src and wb_src are also checked in full below.
	wire [8:0] sigs = {ir_we, ab_we, alu_src, aluout_we, mem_we, mdr_we, reg_we, wb_src[0], pc_we};

	// state numbers (must match the localparams in control.v)
	localparam FETCH = 3'd0, FETCH_WAIT = 3'd1, DECODE = 3'd2, EXECUTE = 3'd3,
	           MEM = 3'd4, MEM_WAIT = 3'd5, WRITEBACK = 3'd6, HALT = 3'd7;

	initial clk = 0;
	always #5 clk = ~clk;

	// check the current state and signals, then advance one clock
	task step;
		input [2:0] exp_state;
		input [8:0] exp_sigs;
		begin
			step_sel(exp_state, exp_sigs, 2'b00, {1'b0, exp_sigs[1]});
		end
	endtask

	// same check, plus the 2-bit PC-source and write-back-source selects
	task step_sel;
		input [2:0] exp_state;
		input [8:0] exp_sigs;
		input [1:0] exp_pc_src, exp_wb_src;
		begin
			#1;
			if (dut.state !== exp_state || sigs !== exp_sigs || pc_src !== exp_pc_src || wb_src !== exp_wb_src) begin
				$display("FAIL state=%0d (exp %0d) sigs=%b (exp %b) pc_src=%b (exp %b) wb_src=%b (exp %b)",
					dut.state, exp_state, sigs, exp_sigs, pc_src, exp_pc_src, wb_src, exp_wb_src);
				errors = errors + 1;
			end
			else
				$display("PASS state=%0d sigs=%b pc_src=%b wb_src=%b", dut.state, sigs, pc_src, wb_src);
			@(posedge clk);
		end
	endtask

	task set_type;
		input r, i, l, s;
		begin
			is_alu_reg = r; is_alu_imm = i; is_load = l; is_store = s;
			is_branch = 0; is_jal = 0; is_jalr = 0; taken = 0; is_ebreak = 0;
		end
	endtask

	initial begin
		errors = 0;
		en = 1;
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

		$display("--- unsupported (e.g. ebreak): skipped ---");
		set_type(0, 0, 0, 0);
		step(FETCH,      9'b000000000);
		step(FETCH_WAIT, 9'b100000000);
		step(DECODE,     9'b010000000);
		step(EXECUTE,    9'b001100000);   // goes straight back to FETCH

		$display("--- back to FETCH after skip ---");
		step(FETCH,      9'b000000000);

		$display("--- beq, taken: 4 cycles, PC <- PC + imm in EXECUTE ---");
		set_type(0, 0, 0, 0); is_branch = 1; taken = 1;
		step(FETCH_WAIT, 9'b100000000);
		step(DECODE,     9'b010000000);
		step_sel(EXECUTE, 9'b001100001, 2'b01, 2'b00);   // pc_we, pc_src = 01 (target)
		step(FETCH,      9'b000000000);

		$display("--- bne, not taken: PC <- PC + 4 in EXECUTE ---");
		taken = 0;
		step(FETCH_WAIT, 9'b100000000);
		step(DECODE,     9'b010000000);
		step_sel(EXECUTE, 9'b001100001, 2'b00, 2'b00);   // pc_we, pc_src = 00 (PC + 4)
		step(FETCH,      9'b000000000);

		$display("--- jal: rd <- PC + 4, PC <- PC + imm ---");
		set_type(0, 0, 0, 0); is_jal = 1;
		step(FETCH_WAIT, 9'b100000000);
		step(DECODE,     9'b010000000);
		step_sel(EXECUTE,   9'b001100000, 2'b00, 2'b00);
		step_sel(WRITEBACK, 9'b000000101, 2'b01, 2'b10); // reg_we, pc_we; link, target
		step(FETCH,      9'b000000000);

		$display("--- jalr: rd <- PC + 4, PC <- (rs1 + imm) & ~1 ---");
		set_type(0, 0, 0, 0); is_jalr = 1;
		step(FETCH_WAIT, 9'b100000000);
		step(DECODE,     9'b010000000);
		step_sel(EXECUTE,   9'b001100000, 2'b00, 2'b00); // ALU computes rs1 + imm
		step_sel(WRITEBACK, 9'b000000101, 2'b10, 2'b10); // PC from ALUOut, link
		step(FETCH,      9'b000000000);

		$display("--- en = 0: frozen in WRITEBACK, nothing fires ---");
		set_type(1, 0, 0, 0);
		step(FETCH_WAIT, 9'b100000000);
		step(DECODE,     9'b010000000);
		step(EXECUTE,    9'b000100000);
		en = 0;
		step(WRITEBACK,  9'b000000000);
		step(WRITEBACK,  9'b000000000);
		step(WRITEBACK,  9'b000000000);
		en = 1;
		step(WRITEBACK,  9'b000000101);
		step(FETCH,      9'b000000000);

		$display("--- ebreak: EXECUTE -> HALT, then frozen with every signal off ---");
		set_type(0, 0, 0, 0); is_ebreak = 1;
		step(FETCH_WAIT, 9'b100000000);
		step(DECODE,     9'b010000000);
		step(EXECUTE,    9'b001100000);
		step(HALT,       9'b000000000);
		step(HALT,       9'b000000000);
		step(HALT,       9'b000000000);   // stays put: no PC change, no writes
		is_ebreak = 0;                     // even if the flags change, HALT holds
		step(HALT,       9'b000000000);
		reset = 1; @(posedge clk); #1 reset = 0;   // hold reset across the clock edge
		step(FETCH,      9'b000000000);   // only reset gets out

		$display("Done: %0d errors", errors);
		$stop;
	end
endmodule
