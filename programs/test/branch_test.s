        addi x1, x0, 0        # a = F0
        addi x2, x0, 1        # b = F1
        addi x5, x0, 13       # loop counter
loop:   add  x3, x1, x2       # next = a + b
        addi x1, x2, 0        # a = b
        addi x2, x3, 0        # b = next
        addi x5, x5, -1       # counter--
        bne  x5, x0, loop     # repeat 13 times  -> x2 = 377
        sw   x2, 0(x0)
        lw   x7, 0(x0)        # x7 = 377 via memory
        addi x10, x0, -1
        addi x11, x0, 1
        blt  x10, x11, s1     # signed: -1 < 1  -> taken
        addi x12, x0, 99      # skipped
s1:     bltu x10, x11, s2     # unsigned: 0xFFFFFFFF < 1 -> not taken
        addi x13, x0, 7       # executed
s2:     beq  x11, x11, s3     # taken
        addi x14, x0, 99      # skipped
s3:     bge  x11, x10, s4     # 1 >= -1 -> taken
        addi x15, x0, 99      # skipped
s4:     bgeu x11, x10, s5     # 1 >= 0xFFFFFFFF unsigned -> not taken
        addi x16, x0, 5       # executed
s5:     jal  x8, func         # call: x8 = return address
        addi x17, x0, 1       # runs after return
        ebreak
func:   addi x9, x0, 42
        jalr x0, 0(x8)        # return
