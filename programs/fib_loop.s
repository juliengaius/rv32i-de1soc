# fib_loop.s: compute N Fibonacci terms, write each one to display RAM (0x800, 0x804, ...)
        addi x31, x0, 1024      # x31 = 0x400, the I/O base
        addi x6,  x31, 0        # x6 = write pointer; 1024(x6) = display word 0
        addi x1,  x0, 0         # a = F(0)
        addi x2,  x0, 1         # b = F(1)
        addi x5,  x0, 24        # N = number of terms
loop:   sw   x2, 1024(x6)       # put the current term on screen
        addi x6,  x6, 4         # move to the next display word
        add  x3,  x2, x1        # next = a + b
        addi x1,  x2, 0         # a = b
        addi x2,  x3, 0         # b = next
        addi x5,  x5, -1        # one fewer term left
        bne  x5, x0, loop       # repeat until the count hits 0
        ebreak                  # done: CPU halts
