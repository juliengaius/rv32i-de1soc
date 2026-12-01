module view_toggle(clk, reset, key_n, view);
	input clk, reset, key_n;
	output reg view;

	wire press;

	key_pulse kp(.clk(clk), .reset(reset), .key_n(key_n), .pulse(press));

	always @(posedge clk) begin
		if (reset)
			view <= 1'b0;
		else if (press)
			view <= ~view;
	end
endmodule
