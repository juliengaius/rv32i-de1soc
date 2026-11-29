module regfile(clk, we, rs1, rs2, rd, wdata, rdata1, rdata2, dbg_sel, dbg_data);
	input clk, we;
	input [4:0] rs1, rs2, rd;
	input [31:0] wdata;
	input [4:0] dbg_sel;
	output [31:0] dbg_data;
	output [31:0] rdata1, rdata2;
	
	reg [31:0] regs [0:31];
	
	always@(posedge clk) begin
		if (we && (rd != 5'd0))
		regs[rd] <= wdata;
	end
	
	assign dbg_data = (dbg_sel == 5'd0) ? 32'd0 : regs[dbg_sel];
	assign rdata1 = (rs1 == 5'd0) ? 32'd0 : regs[rs1];
	assign rdata2 = (rs2 == 5'd0) ? 32'd0 : regs[rs2];

endmodule
