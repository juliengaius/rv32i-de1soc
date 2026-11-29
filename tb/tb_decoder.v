`timescale 1ns/1ps
module tb_decoder;
	reg [31:0] instr;
	wire [4:0] rs1, rs2, rd;
	wire [2:0] funct3;
	wire [3:0] alu_op;
	wire is_lui, is_auipc, is_jal, is_jalr, is_branch, is_load, is_store, is_alu_imm, is_alu_reg;
	integer errors;
	decoder dut(.instr(instr), .rs1(rs1), .rs2(rs2), .rd(rd), .funct3(funct3), .alu_op(alu_op),
		.is_lui(is_lui), .is_auipc(is_auipc), .is_jal(is_jal), .is_jalr(is_jalr),
		.is_branch(is_branch), .is_load(is_load), .is_store(is_store),
		.is_alu_imm(is_alu_imm), .is_alu_reg(is_alu_reg));
	wire [8:0] flags = {is_lui, is_auipc, is_jal, is_jalr, is_branch, is_load, is_store, is_alu_imm, is_alu_reg};
	task check;
		input [31:0] in_instr;
		input [8:0] exp_flags;
		input [3:0] exp_op;
		input [4:0] exp_rd, exp_rs1, exp_rs2;
		begin
			instr = in_instr;
			#10;
			if (flags !== exp_flags || alu_op !== exp_op || rd !== exp_rd || rs1 !== exp_rs1 || rs2 !== exp_rs2) begin
				$display("FAIL instr=%h flags=%b(exp %b) op=%b(exp %b) rd=%0d rs1=%0d rs2=%0d",
					in_instr, flags, exp_flags, alu_op, exp_op, rd, rs1, rs2);
				errors = errors + 1;
			end
			else
				$display("PASS instr=%h flags=%b op=%b", in_instr, flags, alu_op);
		end
	endtask
	initial begin
		errors = 0;
		check(32'h002081B3, 9'b000000001, 4'b0000, 5'd3,  5'd1,  5'd2);
		check(32'h402081B3, 9'b000000001, 4'b1000, 5'd3,  5'd1,  5'd2);
		check(32'h4020D1B3, 9'b000000001, 4'b1101, 5'd3,  5'd1,  5'd2);
		check(32'hFFB00093, 9'b000000010, 4'b0000, 5'd1,  5'd0,  5'd27);
		check(32'h4040D193, 9'b000000010, 4'b1101, 5'd3,  5'd1,  5'd4);
		check(32'h0040D193, 9'b000000010, 4'b0101, 5'd3,  5'd1,  5'd4);
		check(32'h0080A103, 9'b000001000, 4'b0000, 5'd2,  5'd1,  5'd8);
		check(32'h0020A623, 9'b000000100, 4'b0000, 5'd12, 5'd1,  5'd2);
		check(32'h00208863, 9'b000010000, 4'b0000, 5'd16, 5'd1,  5'd2);
		check(32'h001000EF, 9'b001000000, 4'b0000, 5'd1,  5'd0,  5'd1);
		check(32'hFF0100E7, 9'b000100000, 4'b0000, 5'd1,  5'd2,  5'd16);
		check(32'h123452B7, 9'b100000000, 4'b0000, 5'd5,  5'd8,  5'd3);
		check(32'hFFFFF317, 9'b010000000, 4'b0000, 5'd6,  5'd31, 5'd31);
		$display("Done: %0d errors", errors);
		$stop;
	end
endmodule
