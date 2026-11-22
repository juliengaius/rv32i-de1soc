module cpu(clk, reset, imem_rdata, dmem_rdata, pc, dmem_addr, dmem_wdata, dmem_we);
	input clk, reset;
	input [31:0] imem_rdata, dmem_rdata;      // from memories
	output [31:0] pc, dmem_addr, dmem_wdata;  // to memories
	output dmem_we;                           // store enable to data RAM

	// control signals: FSM -> datapath
	wire ir_we, ab_we, alu_src, aluout_we, mdr_we, reg_we, wb_sel, pc_we;
	// instruction-type flags: datapath -> FSM
	wire is_alu_reg, is_alu_imm, is_load, is_store;

	control ctl(.clk(clk), .reset(reset),
		.is_alu_reg(is_alu_reg), .is_alu_imm(is_alu_imm), .is_load(is_load), .is_store(is_store),
		.ir_we(ir_we), .ab_we(ab_we), .alu_src(alu_src), .aluout_we(aluout_we), .mem_we(dmem_we),
		.mdr_we(mdr_we), .reg_we(reg_we), .wb_sel(wb_sel), .pc_we(pc_we));

	datapath dp(.clk(clk), .reset(reset),
		.ir_we(ir_we), .ab_we(ab_we), .alu_src(alu_src), .aluout_we(aluout_we), .mdr_we(mdr_we),
		.reg_we(reg_we), .wb_sel(wb_sel), .pc_we(pc_we),
		.imem_rdata(imem_rdata), .dmem_rdata(dmem_rdata),
		.pc(pc), .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata),
		.is_alu_reg(is_alu_reg), .is_alu_imm(is_alu_imm), .is_load(is_load), .is_store(is_store));

endmodule
