`timescale 1ns/1ps
// Program test: alu_explorer (address 0x100). Runs forever, so the testbench
// changes the "switches" and the KEY2 counter while it runs and checks that the
// display words follow. The testbench stands in for mmio: registered reads at
// 0x400 (A), 0x404 (B), 0x408 (op_count); writes at 0x800+ go to display RAM.
module tb_alu_explorer;
	reg clk, reset, en;
	reg [31:0] reset_pc;
	wire [31:0] pc, dmem_addr, dmem_wdata, dbg_data;
	wire dmem_we;
	wire [2:0] state;
	wire halted;
	reg [31:0] imem_rdata, dmem_rdata;
	reg [4:0] dbg_sel;
	integer errors, k;

	reg [2:0] sw_a, sw_b;          // SW5-3 and SW2-0
	reg [31:0] op_count;           // KEY2 press counter

	cpu dut(.clk(clk), .reset(reset), .en(en), .reset_pc(reset_pc),
		.imem_rdata(imem_rdata), .dmem_rdata(dmem_rdata),
		.pc(pc), .dmem_addr(dmem_addr), .dmem_wdata(dmem_wdata), .dmem_we(dmem_we),
		.dbg_sel(dbg_sel), .dbg_data(dbg_data), .state(state), .halted(halted));

	reg [31:0] rom  [0:255];
	reg [31:0] ram  [0:255];
	reg [31:0] disp [0:63];

	always @(posedge clk) imem_rdata <= rom[pc[9:2]];
	always @(posedge clk) begin
		if (dmem_we) begin
			if (dmem_addr >= 32'h800 && dmem_addr <= 32'h8FF) disp[dmem_addr[7:2]] <= dmem_wdata;
			else if (dmem_addr < 32'h400) ram[dmem_addr[9:2]] <= dmem_wdata;
			else begin $display("FAIL write to unmapped address 0x%h", dmem_addr); errors = errors + 1; end
		end
		case (dmem_addr)                       // registered read, like mmio
			32'h400: dmem_rdata <= {29'd0, sw_a};
			32'h404: dmem_rdata <= {29'd0, sw_b};
			32'h408: dmem_rdata <= op_count;
			default: dmem_rdata <= ram[dmem_addr[9:2]];
		endcase
	end

	initial clk = 0;
	always #5 clk = ~clk;

	// set inputs, let the loop run a few passes, check the four display words
	task try;
		input [2:0] a, b;
		input [31:0] count;
		input [31:0] expected;
		input [8*4-1:0] name;
		begin
			sw_a = a; sw_b = b; op_count = count;
			repeat (400) @(posedge clk);       // one pass is about 100 cycles
			if (disp[0] !== a || disp[1] !== b || disp[2] !== (count & 7) || disp[3] !== expected) begin
				$display("FAIL %0s A=%0d B=%0d count=%0d: screen shows %0d %0d %0d %0d, expected result %0d",
					name, a, b, count, disp[0], disp[1], disp[2], $signed(disp[3]), $signed(expected));
				errors = errors + 1;
			end
			else $display("PASS %0s: %0d, %0d -> %0d (op_count %0d)", name, a, b, $signed(disp[3]), count);
		end
	endtask

	integer pass_start, pass_cycles;

	initial begin
		errors = 0; en = 1; dbg_sel = 0;
		sw_a = 0; sw_b = 0; op_count = 0;
		for (k = 0; k < 256; k = k + 1) begin rom[k] = 32'h00000013; ram[k] = 0; end
		for (k = 0; k < 64; k = k + 1) disp[k] = 32'hDEADBEEF;
		$readmemh("programs/alu_explorer.hex", rom, 64);        // word 64 = address 0x100

		reset_pc = 32'h100;
		reset = 1; @(posedge clk); @(posedge clk); #1 reset = 0;

		try(5, 3, 0, 8,   "add ");
		try(5, 3, 1, 2,   "sub ");
		try(2, 6, 1, -4,  "neg ");   // 2 - 6 = -4: negative result
		try(5, 3, 2, 1,   "and ");
		try(5, 3, 3, 7,   "or  ");
		try(5, 3, 4, 6,   "xor ");   // 101 ^ 011 = 110
		try(5, 5, 4, 0,   "xorA");   // A xor A = 0
		try(1, 7, 5, 128, "sll ");   // 1 << 7
		try(5, 3, 5, 40,  "sll ");   // 5 << 3
		try(7, 1, 6, 3,   "srl ");   // 7 >> 1
		try(7, 3, 6, 0,   "srl ");   // 7 >> 3
		try(2, 6, 7, 1,   "slt ");   // 2 < 6 -> 1
		try(6, 2, 7, 0,   "slt ");   // 6 < 2 -> 0
		try(4, 4, 7, 0,   "slt ");   // equal -> 0
		try(5, 3, 8, 8,   "wrap");   // op_count 8 wraps back to add
		try(1, 7, 13, 128,"sll ");   // op_count 13 -> op 5 (13 mod 8), switches changed with no reset

		// time one full pass (between two visits to the top of the loop)
		@(posedge clk); while (pc !== 32'h104) @(posedge clk);
		pass_start = $time;
		@(posedge clk); while (pc === 32'h104) @(posedge clk);
		while (pc !== 32'h104) @(posedge clk);
		pass_cycles = ($time - pass_start) / 10;
		$display("One pass of the loop: %0d cycles", pass_cycles);
		if (halted) begin $display("FAIL halted: this program should run forever"); errors = errors + 1; end

		$display("Done: %0d errors", errors);
		$stop;
	end
endmodule
