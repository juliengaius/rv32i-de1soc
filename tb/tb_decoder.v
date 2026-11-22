`timescale 1ns/1ps
module tb_decoder;
	reg [31:0] instr;
	wire [4:0] rs1, rs2, rd;
	wire [2:0] funct3;
	wire [3:0] alu_op;
	wire is_lui, is_auipc, is_jal, is_jalr, is_branch, is_load, is_store, is_alu_imm, is_alu_reg;
	integer errors;

decoder dut(.instr(instr), .rs1(rs1), .rs2(rs2), .rd(rd), .funct3(funct3), .alu_op(alu_op),
	.is_lui(is_lui), .is_auipc(is_auipc), .is_jal(is_jal), .is_jalr(is_jalr), .is_branch(is_branch),
	.is_load(is_load), .is_store(is_store), .is_alu_imm(is_alu_imm), .is_alu_reg(is_alu_reg));

// flags packed: {lui, auipc, jal, jalr, branch, load, store, alu_imm, alu_reg}
wire [8:0] flags = {is_lui, is_auipc, is_jal, is_jalr, is_branch, is_load, is_store, is_alu_imm, is_alu_reg};

task check;
	input [31:0] in_instr;
	input [4:0] e_rd, e_rs1, e_rs2;
	input [3:0] e_alu_op;
	input [8:0] e_flags;
	begin
		instr = in_instr;
		#10;
		if (rd !== e_rd || rs1 !== e_rs1 || rs2 !== e_rs2 || alu_op !== e_alu_op || flags !== e_flags) begin
			$display("FAIL instr=%h rd=%0d rs1=%0d rs2=%0d alu_op=%b flags=%b", in_instr, rd, rs1, rs2, alu_op, flags);
			errors = errors + 1;
		end
		else
		$display("PASS instr=%h alu_op=%b flags=%b", in_instr, alu_op, flags);
	end
endtask

initial begin
errors = 0;

// R type: alu_op = {instr[30], funct3}
check(32'h002081B3, 5'd3, 5'd1, 5'd2, 4'b0000, 9'b000000001);  // add  x3, x1, x2
check(32'h40110233, 5'd4, 5'd2, 5'd1, 4'b1000, 9'b000000001);  // sub  x4, x2, x1
check(32'h001223B3, 5'd7, 5'd4, 5'd1, 4'b0010, 9'b000000001);  // slt  x7, x4, x1
check(32'h4020D1B3, 5'd3, 5'd1, 5'd2, 4'b1101, 9'b000000001);  // sra  x3, x1, x2

// I type ALU: bit 30 only counts for shift-right
check(32'hFFB00093, 5'd1, 5'd0, 5'd27, 4'b0000, 9'b000000010); // addi x1, x0, -5 (bit 30 set by imm, still ADD)
check(32'h0040F093, 5'd1, 5'd1, 5'd4, 4'b0111, 9'b000000010);  // andi x1, x1, 4
check(32'h4030D093, 5'd1, 5'd1, 5'd3, 4'b1101, 9'b000000010);  // srai x1, x1, 3
check(32'h0030D093, 5'd1, 5'd1, 5'd3, 4'b0101, 9'b000000010);  // srli x1, x1, 3

// loads / stores: alu_op = ADD for address
check(32'h0080A103, 5'd2, 5'd1, 5'd8, 4'b0000, 9'b000001000);  // lw x2, 8(x1)
check(32'h00302423, 5'd8, 5'd0, 5'd3, 4'b0000, 9'b000000100);  // sw x3, 8(x0)

// other types (flags only)
check(32'h000120B7, 5'd1, 5'd2, 5'd0, 4'b0000, 9'b100000000);  // lui   x1, 0x12
check(32'h00208463, 5'd8, 5'd1, 5'd2, 4'b0000, 9'b000010000);  // beq   x1, x2, 8
check(32'h008000EF, 5'd1, 5'd0, 5'd8, 4'b0000, 9'b001000000);  // jal   x1, 8

$display("Done: %0d errors", errors);
$stop;
end
endmodule
