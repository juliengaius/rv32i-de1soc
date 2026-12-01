module op_counter(clk, reset, key_n, count);
	input clk, reset, key_n;
	output reg [31:0] count;

	wire press;

	key_pulse kp(.clk(clk), .reset(reset), .key_n(key_n), .pulse(press));

	always @(posedge clk) begin
		if (reset)
			count <= 32'd0;
		else if (press)
			count <= count + 32'd1;
	end
endmodule
