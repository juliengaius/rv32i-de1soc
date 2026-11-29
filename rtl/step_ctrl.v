module step_ctrl(clk, reset, key_n, run, en);
    parameter RUN_MAX = 5000000;
    input clk, reset;
    input key_n;
    input run;
    output en;
    reg k1, k2, k_prev;
    reg [22:0] count;
    wire press, tick;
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
    assign press = k_prev & ~k2;
    always @(posedge clk) begin
        if (reset || count == RUN_MAX - 1)
            count <= 23'd0;
        else
            count <= count + 23'd1;
    end
    assign tick = (count == RUN_MAX - 1);
    assign en = run ? tick : press;
endmodule
