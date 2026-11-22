module datapath(clk, reset, ir_we, ab_we, alu_src, aluout_we, mdr_we, reg_we, wb_sel, pc_we, imem_rdata, dmem_rdata, pc, dmem_addr, dmem_wdata, is_alu_reg, is_alu_imm, is_load, is_store);
	input clk, reset;
	input ir_we, ab_we, alu_src, aluout_we, mdr_we, reg_we, wb_sel, pc_we; 
	input [31:0] imem_rdata, dmem_rdata;     
	output reg [31:0] pc;  
	output [31:0] dmem_addr, dmem_wdata;  
	output is_alu_reg, is_alu_imm, is_load, is_store;  
	reg [31:0] ir, a, b, aluout, mdr;
	wire [4:0] rs1, rs2, rd;
	wire [2:0] funct3;
	wire [3:0] alu_op;
	wire [31:0] imm, rdata1, rdata2, alu_b, alu_result, wb_data;
	wire is_lui, is_auipc, is_jal, is_jalr, is_branch; 
	decoder dec(.instr(ir), .rs1(rs1), .rs2(rs2), .rd(rd), .funct3(funct3), .alu_op(alu_op), .is_lui(is_lui), .is_auipc(is_auipc), .is_jal(is_jal), .is_jalr(is_jalr), .is_branch(is_branch), .is_load(is_load), .is_store(is_store), .is_alu_imm(is_alu_imm), .is_alu_reg(is_alu_reg));
	immgen ig(.instr(ir), .imm(imm));
	regfile rff(.clk(clk), .we(reg_we), .rs1(rs1), .rd(rd), .rs2(rs2), .wdata(wb_data), .rdata1(rdata1), .rdata2(rdata2));
	alu alu0(.a(a), .b(alu_b), .alu_op(alu_op), .result(alu_result));
	assign alu_b = alu_src ? imm : b;
	assign wb_data = wb_sel ? mdr : aluout;
	always @(posedge clk) begin
		if (reset) begin
			pc <= 32'd0;
			ir <= 32'd0; a <= 32'd0; b <= 32'd0; aluout <= 32'd0; mdr <= 32'd0;
		end
		else begin
			if (ir_we) ir <= imem_rdata;
			if (ab_we) begin a <= rdata1; b <= rdata2; end
			if (aluout_we) aluout <= alu_result;
			if (mdr_we) mdr <= dmem_rdata;
			if (pc_we) pc <= pc + 32'd4;
		end
	end
	assign dmem_addr = aluout;
	assign dmem_wdata = b;
endmodule
