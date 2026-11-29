module step_ctrl(clk, reset, key_n, run, en);
    parameter RUN_MAX = 5000000;        // 0.1 s at 50 MHz
    input clk, reset;
    input key_n;                        // KEY[1], active low (0 = pressed)
    input run;                          // SW[9]: 1 = run mode, 0 = step mode
    output en;


    reg k1, k2, k_prev;                 // 2-FF synchronizer + previous value
    reg [22:0] count;
    wire press, tick;


    // 1. synchronize the key, and remember last cycle's value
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


    // 2. press = was released last cycle (1) AND pressed now (0)
    assign press = k_prev & ~k2;


    // 3. run mode: a counter that wraps every RUN_MAX cycles
    always @(posedge clk) begin
        if (reset || count == RUN_MAX - 1)
            count <= 23'd0;
        else
            count <= count + 1;
    end
    assign tick = (count == RUN_MAX - 1);


    // 4. choose the source of en
    assign en = run ? tick : press;
endmodule
