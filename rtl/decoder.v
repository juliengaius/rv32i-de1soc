module decoder(instr, rs1, rs2, rd, funct3, alu_op, is_lui, is_auipc, is_jal, is_jalr, is_branch, is_load, is_store, is_alu_imm, is_alu_reg, is_ebreak);
	input [31:0] instr;
	output[4:0] rs1, rs2, rd;
	output [2:0] funct3;
	output reg [3:0] alu_op;
	output is_lui, is_auipc, is_jal, is_jalr, is_branch, is_load, is_store, is_alu_imm, is_alu_reg, is_ebreak;
	assign is_ebreak = (instr == 32'h00100073); //from fib.hex and branch_test.hex
	
	wire [6:0] opcode;
	assign opcode = instr[6:0];
	
	assign rd = instr[11:7];
	assign funct3 = instr[14:12];
	assign rs1 = instr[19:15];
	assign rs2 = instr[24:20];
	
	assign is_lui = (opcode == 7'b0110111);
	assign is_auipc = (opcode == 7'b0010111);
	assign is_jal = (opcode == 7'b1101111);
	assign is_jalr = (opcode == 7'b1100111);
	assign is_branch = (opcode == 7'b1100011);
	assign is_load = (opcode == 7'b0000011);
	assign is_store = (opcode == 7'b0100011);
	assign is_alu_imm = (opcode == 7'b0010011);
	assign is_alu_reg = (opcode == 7'b0110011);
	
	always @(*) begin
		if (is_alu_reg)
			alu_op = {instr[30], funct3};
		else if (is_alu_imm)
			alu_op = (funct3 == 3'b101) ? {instr[30], funct3} : {1'b0, funct3};
		else
			alu_op = 4'b0000;
	end
endmodule
	