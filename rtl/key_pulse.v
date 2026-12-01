module key_pulse(clk, reset, key_n, pulse);
	input clk, reset, key_n;
	output pulse;

	reg k1, k2, k_prev;

	always @(posedge clk) begin
		if (reset) begin
			k1 <= 1'b1; k2 <= 1'b1; k_prev <= 1'b1;
		end
		else begin
			k1 <= key_n;
			k2 <= k1;
			k_prev <= k2;
		end
	end

	assign pulse = k_prev & ~k2;
endmodule
