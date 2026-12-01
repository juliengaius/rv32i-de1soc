# alu_explorer.s: live ALU. A = SW5-3, B = SW2-0, KEY2 cycles through 8 operations.
# op: 0 add, 1 sub, 2 and, 3 or, 4 xor, 5 sll, 6 srl, 7 slt
        addi x31, x0, 1024      # x31 = 0x400, the I/O base
loop:   lw   x1, 0(x31)         # A        (0x400)
        lw   x2, 4(x31)         # B        (0x404)
        lw   x3, 8(x31)         # op_count (0x408)
        andi x3, x3, 7          # op = op_count mod 8 (keep only the low 3 bits)
        beq  x3, x0, do_add     # op 0?
        addi x4, x0, 1
        beq  x3, x4, do_sub     # op 1?
        addi x4, x0, 2
        beq  x3, x4, do_and     # op 2?
        addi x4, x0, 3
        beq  x3, x4, do_or      # op 3?
        addi x4, x0, 4
        beq  x3, x4, do_xor     # op 4?
        addi x4, x0, 5
        beq  x3, x4, do_sll     # op 5?
        addi x4, x0, 6
        beq  x3, x4, do_srl     # op 6?
        slt  x5, x1, x2         # else: op 7, set if A < B (signed)
        jal  x0, show
do_add: add  x5, x1, x2
        jal  x0, show
do_sub: sub  x5, x1, x2
        jal  x0, show
do_and: and  x5, x1, x2
        jal  x0, show
do_or:  or   x5, x1, x2
        jal  x0, show
do_xor: xor  x5, x1, x2
        jal  x0, show
do_sll: sll  x5, x1, x2         # A shifted left by B
        jal  x0, show
do_srl: srl  x5, x1, x2         # A shifted right by B (zeros in)
show:   sw   x1, 1024(x31)      # word 0 = A       (0x800)
        sw   x2, 1028(x31)      # word 1 = B       (0x804)
        sw   x3, 1032(x31)      # word 2 = op      (0x808)
        sw   x5, 1036(x31)      # word 3 = result  (0x80C)
        jal  x0, loop           # forever: no ebreak
