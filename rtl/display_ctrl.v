module display_ctrl(clk, reset, view, mode, pc, ir, a, b, aluout, mdr, state, taken, halted,
                    dbg_sel, dbg_data, disp_raddr, disp_rdata,
                    vga_x, vga_y, vga_color, vga_write);
	parameter SCREEN_FILE = "screens.hex";
	parameter FONT_FILE = "font.hex";
	parameter LIST_FILE = "listing.hex";

	input clk, reset, view, taken, halted;
	input [1:0] mode;
	input [31:0] pc, ir, a, b, aluout, mdr, dbg_data, disp_rdata;
	input [2:0] state;
	output [4:0] dbg_sel;
	output [5:0] disp_raddr;
	output reg [8:0] vga_x;
	output reg [7:0] vga_y;
	output reg [8:0] vga_color;
	output reg vga_write;

	localparam K_TEXT = 4'd0, K_HEX = 4'd1, K_HEXD = 4'd2, K_BIT = 4'd3, K_OP = 4'd4,
	           K_LIST = 4'd5, K_SEL = 4'd6, K_BAR = 4'd7, K_MSG = 4'd8;
	localparam P_BG = 4'd0, P_DIM = 4'd2, P_CYAN = 4'd6, P_YEL = 4'd8, P_RED = 4'd10;

	function [8:0] palette;
		input [3:0] i;
		case (i)
			4'd0:  palette = 9'b000_000_001;
			4'd1:  palette = 9'b001_001_010;
			4'd2:  palette = 9'b010_010_011;
			4'd3:  palette = 9'b000_000_010;
			4'd4:  palette = 9'b100_100_101;
			4'd5:  palette = 9'b111_111_111;
			4'd6:  palette = 9'b000_110_111;
			4'd7:  palette = 9'b010_111_010;
			4'd8:  palette = 9'b111_111_001;
			4'd9:  palette = 9'b111_100_000;
			default: palette = 9'b111_010_010;
		endcase
	endfunction

	function [7:0] hexc;
		input [3:0] n;
		hexc = (n < 4'd10) ? 8'd48 + n : 8'd55 + n;
	endfunction

	function [7:0] pick;
		input [127:0] s;
		input [3:0] i;
		pick = s[8 * (15 - i) +: 8];
	endfunction

	reg [8:0] x;
	reg [7:0] y;

	always @(posedge clk) begin
		if (reset) begin
			x <= 9'd0; y <= 8'd0;
		end
		else if (x == 9'd319) begin
			x <= 9'd0;
			y <= (y == 8'd239) ? 8'd0 : y + 8'd1;
		end
		else
			x <= x + 9'd1;
	end

	reg [31:0] pc_s, ir_s, a_s, b_s, alu_s, mdr_s;
	reg [2:0] state_s;
	reg taken_s, halted_s;

	always @(posedge clk) begin
		if (reset || (x == 9'd319 && y == 8'd239)) begin
			pc_s <= pc; ir_s <= ir; a_s <= a; b_s <= b; alu_s <= aluout; mdr_s <= mdr;
			state_s <= state; taken_s <= taken; halted_s <= halted;
		end
	end

	wire [1:0] prog = pc_s[9:8];

	reg [23:0] screen [0:16383];
	initial $readmemh(SCREEN_FILE, screen);

	reg [23:0] cell1;
	reg [8:0] x1;
	reg [7:0] y1;

	always @(posedge clk) begin
		cell1 <= screen[{view, prog, y[7:3], x[8:3]}];
		x1 <= x; y1 <= y;
	end

	wire [3:0] kind1 = cell1[15:12];
	wire [11:0] p1 = cell1[11:0];
	wire [7:0] line = {2'b00, pc_s[7:2]} + p1[8:6] - 8'd3;
	wire [7:0] list_q;

	assign dbg_sel = p1[7:3];
	assign disp_raddr = (kind1 == K_BIT) ? p1[10:5] : (kind1 == K_SEL) ? 6'd2 : p1[8:3];

	listing_rom #(.INIT_FILE(LIST_FILE)) lrom(.clk(clk), .addr({prog, line[5:0], p1[5:0]}), .q(list_q));

	reg [31:0] cpu_val;
	always @(*) begin
		case (p1[5:3])
			3'd0: cpu_val = pc_s;
			3'd1: cpu_val = ir_s;
			3'd2: cpu_val = a_s;
			3'd3: cpu_val = b_s;
			3'd4: cpu_val = alu_s;
			default: cpu_val = mdr_s;
		endcase
	end

	reg [23:0] cell2;
	reg [8:0] x2;
	reg [7:0] y2;
	reg [31:0] reg2, cpu2;
	reg line_ok2;

	always @(posedge clk) begin
		cell2 <= cell1; x2 <= x1; y2 <= y1;
		reg2 <= dbg_data;
		cpu2 <= cpu_val;
		line_ok2 <= (line[7:6] == 2'b00);
	end

	wire [3:0] kind = cell2[15:12];
	wire [11:0] p = cell2[11:0];
	wire [5:0] id = p[8:3];
	wire [2:0] nib = p[2:0];
	wire [31:0] val = (kind == K_HEX) ? (id[5] ? cpu2 : reg2) : disp_rdata;
	wire [6:0] opcode = ir_s[6:0];
	wire is_branch = (opcode == 7'b1100011);
	wire is_jump = (opcode == 7'b1101111) || (opcode == 7'b1100111);
	wire writes_rd = !(opcode == 7'b0100011 || is_branch || opcode == 7'b1110011) && (ir_s[11:7] != 5'd0);
	wire [7:0] bar_h = 8'd192 - y2;
	wire [8:0] bar_top = (disp_rdata > 32'd45) ? 9'd135 : {1'b0, disp_rdata[7:0]} * 9'd3;
	wire [2:0] sel_target = p[10] ? disp_rdata[2:0] : state_s;   // ALU explorer: op 0-7

	reg [7:0] ch;
	reg [3:0] fgi, bgi;

	always @(*) begin
		ch = p[7:0];
		fgi = cell2[23:20];
		bgi = cell2[19:16];
		case (kind)
			K_HEX, K_HEXD: begin
				ch = hexc(val >> {nib, 2'b00});
				if (nib != 3'd0 && (val >> {nib, 2'b00}) == 32'd0)
					fgi = P_DIM;
				if (kind == K_HEX && !id[5] && writes_rd && id[4:0] == ir_s[11:7])
					fgi = P_YEL;
			end
			K_BIT: begin
				ch = val[p[4:0]] ? "1" : "0";
				fgi = val[p[4:0]] ? P_YEL : P_DIM;
			end
			K_OP:   ch = pick("+ - & | ^ <<>>< ", {val[2:0], p[0]});   // 2 characters per op: + - & | ^ << >> <
			K_LIST: ch = line_ok2 ? list_q : 8'd0;
			K_SEL: begin
				ch = {1'b0, p[6:0]};
				if (p[9:7] == sel_target) begin
					bgi = (!p[10] && state_s == 3'd7) ? P_RED : P_CYAN;
					fgi = P_BG;
				end
			end
			K_BAR: begin
				ch = 8'd0;
				if ({1'b0, bar_h} <= bar_top) bgi = fgi;
			end
			K_MSG: begin
				case (p[11:8])
					4'd0: ch = pick(halted_s ? " HALTED         " : "RUNNING         ", p[3:0]);
					4'd1: ch = pick((mode == 2'd2) ? "FAST            " : (mode == 2'd1) ? "SLOW            " : "STEP            ", p[3:0]);
					default: ch = pick(is_branch ? (taken_s ? "BRANCH TAKEN    " : "BRANCH NOT TAKEN") :
					                   is_jump ? "JUMP            " : "                ", p[3:0]);
				endcase
				if (p[11:8] == 4'd0) fgi = halted_s ? P_RED : 4'd7;
			end
			default: ;
		endcase
	end

	wire [7:0] font_q;
	reg [8:0] x3;
	reg [7:0] y3;
	reg [2:0] px3;
	reg [8:0] fg3, bg3;

	font_rom #(.INIT_FILE(FONT_FILE)) fontr(.clk(clk), .addr({ch[6:0], y2[2:0]}), .q(font_q));

	always @(posedge clk) begin
		x3 <= x2; y3 <= y2; px3 <= x2[2:0];
		fg3 <= palette(fgi);
		bg3 <= palette(bgi);
	end

	always @(posedge clk) begin
		if (reset) begin
			vga_write <= 1'b0;
			vga_x <= 9'd0; vga_y <= 8'd0; vga_color <= 9'd0;
		end
		else begin
			vga_write <= 1'b1;
			vga_x <= x3;
			vga_y <= y3;
			vga_color <= font_q[3'd7 - px3] ? fg3 : bg3;
		end
	end
endmodule
