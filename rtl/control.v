module control(clk, reset, en, state, is_alu_reg, is_alu_imm, is_load, is_store, is_ebreak, ir_we, ab_we, alu_src, aluout_we, mem_we, mdr_we, reg_we, pc_src, wb_src, is_branch, is_jal, is_jalr, taken, pc_we);
	input clk, reset, en;
	input is_alu_reg, is_alu_imm, is_load, is_store, is_branch, is_jal, is_jalr, taken, is_ebreak;
	output reg ir_we, ab_we, alu_src, aluout_we, mem_we, mdr_we, reg_we, pc_we;
	output reg [1:0] pc_src, wb_src; 
	output reg [2:0] state;
	
	localparam FETCH = 3'd0;
	localparam FETCH_WAIT = 3'd1;
	localparam DECODE = 3'd2;
	localparam EXECUTE = 3'd3;
	localparam MEM = 3'd4;
	localparam MEM_WAIT = 3'd5;
	localparam WRITEBACK = 3'd6;
	localparam HALT = 3'd7;
	
	reg[2:0] next_state;
	
	always @(posedge clk) begin
		if (reset)
			state <= FETCH;
		else if (en)
			state <= next_state;
	end
	
	always @(*) begin
		case (state)
			FETCH: next_state = FETCH_WAIT;
			FETCH_WAIT: next_state = DECODE;
			DECODE: next_state = EXECUTE;
			EXECUTE: begin
				if (is_ebreak) 
					next_state = HALT;
				else if (is_load || is_store)
					next_state = MEM;
				else if (is_alu_reg || is_alu_imm ||is_jal || is_jalr)
					next_state = WRITEBACK;
				else
					next_state = FETCH;
			end
			MEM: next_state = (is_load) ? MEM_WAIT : FETCH;
			MEM_WAIT: next_state = WRITEBACK;
			WRITEBACK: next_state = FETCH;
			HALT: next_state = HALT;
			default: next_state = FETCH;
		endcase
	end
	
	always @(*) begin
		ir_we = 0; 
		ab_we = 0; 
		alu_src = 0; 
		aluout_we = 0;
		mem_we = 0; 
		mdr_we = 0; 
		reg_we = 0; 
		pc_src = 0;
		wb_src = 0;
		pc_we = 0;
		
		if (en) case(state)
			FETCH: ;
			FETCH_WAIT: ir_we = 1;
			DECODE: ab_we = 1;
			EXECUTE: begin
				aluout_we = 1;
				alu_src = !is_alu_reg;
				if (is_branch) begin
					pc_we = 1;
					pc_src = taken ? 2'b01 : 2'b00;
				end
			end
			MEM: begin
				mem_we = is_store;
				pc_we = is_store;
			end
			MEM_WAIT: mdr_we = 1;
			WRITEBACK: begin
				reg_we = 1;
				pc_we = 1;
				wb_src  = (is_jal || is_jalr) ? 2'b10 : {1'b0, is_load};
				pc_src = is_jal ? 2'b01 : (is_jalr ? 2'b10 : 2'b00);
			end
		endcase
	end
endmodule
