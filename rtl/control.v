module control(clk, reset, is_alu_reg, is_alu_imm, is_load, is_store, ir_we, ab_we, alu_src, aluout_we, mem_we, mdr_we, reg_we, wb_sel, pc_we);
	input clk, reset;
	input is_alu_reg, is_alu_imm, is_load, is_store;
	output reg ir_we, ab_we, alu_src, aluout_we, mem_we, mdr_we, reg_we, wb_sel, pc_we;
	localparam FETCH = 3'd0;
	localparam FETCH_WAIT = 3'd1;
	localparam DECODE = 3'd2;
	localparam EXECUTE = 3'd3;
	localparam MEM = 3'd4;
	localparam MEM_WAIT = 3'd5;
	localparam WRITEBACK = 3'd6;
	reg[2:0] state, next_state;
	always @(posedge clk) begin
		if (reset)
			state <= FETCH;
		else
			state <= next_state;
	end
	always @(*) begin
		case (state)
			FETCH: next_state = FETCH_WAIT;
			FETCH_WAIT: next_state = DECODE;
			DECODE: next_state = EXECUTE;
			EXECUTE: begin
				if (is_load || is_store)
					next_state = MEM;
				else if (is_alu_reg || is_alu_imm)
					next_state = WRITEBACK;
				else
					next_state = FETCH;
			end
			MEM: next_state = (is_load) ? MEM_WAIT : FETCH;
			MEM_WAIT: next_state = WRITEBACK;
			WRITEBACK: next_state = FETCH;
			default: next_state = FETCH;
		endcase
	end
	always @(*) begin
		ir_we = 0; ab_we = 0; alu_src = 0; aluout_we = 0;
		mem_we = 0; mdr_we = 0; reg_we = 0; wb_sel = 0; pc_we = 0;
		case(state)
			FETCH: ;
			FETCH_WAIT: ir_we = 1;
			DECODE: ab_we = 1;
			EXECUTE: begin
				aluout_we = 1;
				alu_src = !is_alu_reg;
			end
			MEM: begin
				mem_we = is_store;
				pc_we = is_store;
			end
			MEM_WAIT: mdr_we = 1;
			WRITEBACK: begin
				reg_we = 1;
				pc_we = 1;
				wb_sel = is_load;
			end
		endcase
	end
endmodule
