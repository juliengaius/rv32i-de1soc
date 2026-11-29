module datapath(clk, reset, ir_we, ab_we, alu_src, aluout_we, mdr_we, reg_we, pc_src, wb_src, pc_we, imem_rdata, dmem_rdata, pc, dmem_addr, dmem_wdata, is_alu_reg, is_alu_imm, is_load, is_store, taken, dbg_sel, dbg_data, reset_pc, is_branch, is_jal, is_jalr, is_ebreak, ir, a, b, aluout, mdr);
	input clk, reset;
	input ir_we, ab_we, alu_src, aluout_we, mdr_we, reg_we, pc_we; 
	input [31:0] imem_rdata, dmem_rdata;    
	input [4:0] dbg_sel;
	input [1:0] pc_src, wb_src;
	input [31:0] reset_pc;
	output is_branch, is_jal, is_jalr;
	
	output [31:0] dbg_data;
	output reg [31:0] pc;  
	output [31:0] dmem_addr, dmem_wdata;  
	output is_alu_reg, is_alu_imm, is_load, is_store, taken, is_ebreak;  
	
	output reg [31:0] ir, a, b, aluout, mdr;
	
	wire is_lui, is_auipc; 
	wire [4:0] rs1, rs2, rd;
	wire [2:0] funct3;
	wire [3:0] alu_op;
	wire [31:0] imm, rdata1, rdata2, alu_b, alu_result, wb_data;
	 
	
	decoder dec(.instr(ir), .rs1(rs1), .rs2(rs2), .rd(rd), .funct3(funct3), .alu_op(alu_op), .is_lui(is_lui), .is_auipc(is_auipc), .is_jal(is_jal), .is_jalr(is_jalr), .is_branch(is_branch), .is_load(is_load), .is_store(is_store), .is_alu_imm(is_alu_imm), .is_alu_reg(is_alu_reg), .is_ebreak(is_ebreak));
	immgen ig(.instr(ir), .imm(imm));
	regfile rff(.clk(clk), .we(reg_we), .rs1(rs1), .rd(rd), .rs2(rs2), .wdata(wb_data), .rdata1(rdata1), .rdata2(rdata2), .dbg_sel(dbg_sel), .dbg_data(dbg_data));
	alu alu0(.a(a), .b(alu_b), .alu_op(alu_op), .result(alu_result));
	branch_cmp bc(.a(a), .b(b), .funct3(funct3), .taken(taken));
	
	assign alu_b = alu_src ? imm : b;
	assign wb_data = (wb_src == 2'b10) ? pc + 32'd4:
						  (wb_src == 2'b01) ? mdr: aluout;
						  
	wire [31:0] pc_next;
	assign pc_next = (pc_src == 2'b10) ? (aluout & ~32'd1):
						  (pc_src == 2'b01) ? (pc + imm) : (pc + 32'd4);
	
	always @(posedge clk) begin
		if (reset) begin
			pc <= reset_pc;
			ir <= 32'd0; a <= 32'd0; b <= 32'd0; aluout <= 32'd0; mdr <= 32'd0;
		end
		
		else begin
			if (ir_we) ir <= imem_rdata;
			if (ab_we) begin a <= rdata1; b <= rdata2; end
			if (aluout_we) aluout <= alu_result;
			if (mdr_we) mdr <= dmem_rdata;
			if (pc_we) pc <= pc_next;
		end
	end
	
	assign dmem_addr = aluout;
	assign dmem_wdata = b;
	
endmodule 
	
			