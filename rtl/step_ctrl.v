module step_ctrl(clk, reset, key_n, run, fast, en);
	parameter RUN_MAX = 5000000;
	input clk, reset;
	input key_n;
	input run;
	input fast;
	output en;

	reg [22:0] count;
	wire press, tick;

	key_pulse kp(.clk(clk), .reset(reset), .key_n(key_n), .pulse(press));

	always @(posedge clk) begin
		if (reset || count == RUN_MAX - 1)
			count <= 23'd0;
		else
			count <= count + 23'd1;
	end

	assign tick = (count == RUN_MAX - 1);
	assign en = fast ? 1'b1 : (run ? tick : press);
endmodule
