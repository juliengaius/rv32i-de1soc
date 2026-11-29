# sort.s: bubble sort 6 numbers. Display words 0-5 = before, 6-11 = the array as it is sorted.
# Words 6-11 start as a copy of the array and are refreshed after every pass, with a pause, so the
# sort can be watched at full speed (SW6). In slow run, stop before the first pause: it is millions of steps.
        addi x31, x0, 1024      # x31 = 0x400, the I/O base
        addi x14, x0, 22        # pause length = 2^22 loop passes (about 0.75 s at 50 MHz)
        addi x13, x0, 1
        sll  x13, x13, x14      # x13 = pause count
# --- store the unsorted array in data RAM at 0x000-0x014 ---
        addi x1, x0, 42
        sw   x1, 0(x0)
        addi x1, x0, 7
        sw   x1, 4(x0)
        addi x1, x0, 19
        sw   x1, 8(x0)
        addi x1, x0, 3
        sw   x1, 12(x0)
        addi x1, x0, 25
        sw   x1, 16(x0)
        addi x1, x0, 11
        sw   x1, 20(x0)
        addi x11, x0, 24        # 6 words * 4 bytes, used by the display loops
# --- show the unsorted array on both rows: words 0-5 (before) and 6-11 (progress) ---
        addi x10, x0, 0         # x10 = byte offset into the array
show1:  lw   x1, 0(x10)         # array[i]
        add  x12, x31, x10      # x12 = 0x400 + offset
        sw   x1, 1024(x12)      # -> 0x800 + offset  (before)
        sw   x1, 1048(x12)      # -> 0x818 + offset  (progress)
        addi x10, x10, 4
        bne  x10, x11, show1
# --- bubble sort ---
        addi x20, x0, 20        # end = offset where this pass stops (shrinks by 4 each pass)
outer:  addi x21, x0, 0         # j = start of the array
inner:  lw   x1, 0(x21)         # x1 = array[j]
        lw   x2, 4(x21)         # x2 = array[j+1]
        bge  x2, x1, noswap     # already in order? skip the swap
        sw   x2, 0(x21)         # swap: smaller one goes first
        sw   x1, 4(x21)
noswap: addi x21, x21, 4        # next pair
        bne  x21, x20, inner    # until j reaches end
# --- end of a pass: show the array as it is now, then pause ---
        addi x10, x0, 0
show2:  lw   x1, 0(x10)
        add  x12, x31, x10
        sw   x1, 1048(x12)      # progress row, words 6-11
        addi x10, x10, 4
        bne  x10, x11, show2
        jal  x15, pause
        addi x20, x20, -4       # the last element is now in place: stop one earlier
        bne  x20, x0, outer     # until no pairs are left
        ebreak
# --- pause: count x13 down to 0, then return (x15 = return address) ---
pause:  addi x16, x13, 0
wait:   addi x16, x16, -1
        bne  x16, x0, wait
        jalr x0, 0(x15)
