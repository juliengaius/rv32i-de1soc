module mmio(clk, addr, we, ram_rdata, disp_rdata, sw_a, sw_b, op_count, ram_we, disp_we, rdata);
	input clk, we;
	input [31:0] addr, ram_rdata, disp_rdata, op_count;
	input [2:0] sw_a, sw_b;
	output ram_we, disp_we;
	output reg [31:0] rdata;

	localparam SEL_RAM = 2'd0, SEL_IO = 2'd1, SEL_DISP = 2'd2, SEL_NONE = 2'd3;

	wire is_ram  = (addr[31:10] == 22'd0);
	wire is_io   = (addr[31:4] == 28'h0000040);
	wire is_disp = (addr[31:8] == 24'h000008);

	reg [1:0] sel_q;
	reg [31:0] io_q;

	assign ram_we  = we & is_ram;
	assign disp_we = we & is_disp;

	always @(posedge clk) begin
		sel_q <= is_ram ? SEL_RAM : (is_io ? SEL_IO : (is_disp ? SEL_DISP : SEL_NONE));
		case (addr[3:2])
			2'd0: io_q <= {29'd0, sw_a};
			2'd1: io_q <= {29'd0, sw_b};
			2'd2: io_q <= op_count;
			default: io_q <= 32'd0;
		endcase
	end

	always @(*) begin
		case (sel_q)
			SEL_RAM:  rdata = ram_rdata;
			SEL_IO:   rdata = io_q;
			SEL_DISP: rdata = disp_rdata;
			default:  rdata = 32'd0;
		endcase
	end
endmodule
