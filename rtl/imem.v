module imem(clk, addr, rdata);
    input clk;
    input [31:0] addr;                  // byte address from the CPU (its pc)
    output reg [31:0] rdata;


    reg [31:0] rom [0:255];             // 256 words


    initial $readmemh("fib.hex", rom);      // program file, in the Quartus project folder


    always @(posedge clk)
        rdata <= rom[addr[9:2]];            
endmodule
