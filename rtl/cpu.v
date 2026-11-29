module cpu(clk, reset, en, reset_pc, imem_rdata, dmem_rdata, pc, dmem_addr, dmem_wdata, dmem_we, dbg_sel, dbg_data, state, ir, a, b, aluout, mdr, taken, halted);
	input clk, reset, en;
	input [31:0] reset_pc;
	input [31:0] imem_rdata, dmem_rdata;      
	output [31:0] pc, dmem_addr, dmem_wdata, ir, a, b, aluout, mdr;  
	output dmem_we, taken, halted;  
	input [4:0] dbg_sel;
	output [31:0] dbg_data;
	output [2:0] state;
	
	assign halted = (state == 3'd7);
	
	wire ir_we, ab_we, alu_src, aluout_we, mdr_we, reg_we, pc_we;
	wire [1:0] pc_src, wb_src;
	wire is_alu_reg, is_alu_imm, is_load, is_store, is_branch, is_jal, is_jalr, is_ebreak;

		control ctl(.clk(clk), .reset(reset), .en(en), .state(state),
		.is_alu_reg(is_alu_reg), .is_alu_imm(is_alu_imm), .is_load(is_load), .is_store(is_store),
		.is_branch(is_branch), .is_jal(is_jal), .is_jalr(is_jalr), .taken(taken), .is_ebreak(is_ebreak),
		.ir_we(ir_we), .ab_we(ab_we), .alu_src(alu_src), .aluout_we(aluout_we), .mem_we(dmem_we),
		.mdr_we(mdr_we), .reg_we(reg_we), .pc_src(pc_src), .wb_src(wb_src), .pc_we(pc_we));

		datapath dp(.clk(clk), .reset(reset), .reset_pc(reset_pc),
		.ir_we(ir_we), .ab_we(ab_we), .alu_src(alu_src), .aluout_we(aluout_we), .mdr_we(mdr_we),
		.reg_we(reg_we), .pc_src(pc_src), .wb_src(wb_src), .pc_we(pc_we),
		.imem_rdata(imem_rdata), .dmem_rdata(dmem_rdata),
		.pc(pc), .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata),
		.is_alu_reg(is_alu_reg), .is_alu_imm(is_alu_imm), .is_load(is_load), .is_store(is_store),
		.is_branch(is_branch), .is_jal(is_jal), .is_jalr(is_jalr), .taken(taken), .is_ebreak(is_ebreak),
		.ir(ir), .a(a), .b(b), .aluout(aluout), .mdr(mdr),
		.dbg_sel(dbg_sel), .dbg_data(dbg_data));

endmodule 