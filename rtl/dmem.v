module dmem(clk, we, addr, wdata, rdata);
    input clk, we;
    input [31:0] addr, wdata;
    output reg [31:0] rdata;


    reg [31:0] ram [0:255];


    always @(posedge clk) begin
        if (we == 1)
            ram[addr[9:2]] <= wdata;
        rdata <= ram[addr[9:2]];
    end
endmodule
